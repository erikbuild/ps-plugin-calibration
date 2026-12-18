-- ABOUTME: Unit tests for the flow-ratio plate generator: the offsets each mode
-- ABOUTME: prints, coupon labels, bed fit, speed capping and per-coupon extrusion.

-- Run from the repo root: lua tests/test_flow_ratio_gen.lua

package.path = "build.erik.calibration/?.lua;tests/?.lua;" .. package.path
local expect = require("expect")
local gen = require("flow_ratio_gen")

--- A CORE One-like setup: 0.4 nozzle (0.2 mm layers), 15 mm3/s filament cap.
local function settings(overrides)
    local S = {
        mode = "coarse", pattern = "archimedean", speed = 0,
        bed_w = 250, bed_d = 220, nozzle = 0.4,
        perimeter_speed = 150, travel_speed = 300,
        vol_cap = 15, filament_d = 1.75, flow_mult = 1.0,
        retract = 0.7, retract_speed = 45, deretract_speed = 25,
        zhop = 0.2, retract_layer_change = true,
    }
    for key, value in pairs(overrides or {}) do S[key] = value end
    return S
end

local function expect_list_near(what, actual, expected, tolerance)
    expect.equal(what .. " count", #actual, #expected)
    for i, want in ipairs(expected) do
        expect.near(what .. " [" .. i .. "]", actual[i], want, tolerance)
    end
end

local function labels(S)
    local out = {}
    for _, pad in ipairs(gen.layout(S).pads) do table.insert(out, pad.label) end
    return table.concat(out, " ")
end

-- the offsets each mode adds to the current extrusion multiplier
expect_list_near("wide offsets", gen.deltas("wide"),
                 {-0.20, -0.15, -0.10, -0.05, 0.0, 0.05, 0.10, 0.15, 0.20}, 1e-12)
expect_list_near("coarse offsets", gen.deltas("coarse"),
                 {-0.05, -0.04, -0.03, -0.02, -0.01, 0.0,
                  0.01, 0.02, 0.03, 0.04, 0.05}, 1e-12)
expect_list_near("fine offsets", gen.deltas("fine"),
                 {-0.04, -0.035, -0.03, -0.025, -0.02, -0.015, -0.01, -0.005, 0.0,
                  0.005, 0.01, 0.015, 0.02, 0.025, 0.03, 0.035}, 1e-12)

-- a mode the dialog does not offer prints the coarse plate
expect.equal("unknown mode coupon count", #gen.deltas("bogus"), 11)
expect.equal("missing mode coupon count", #gen.deltas(nil), 11)

-- coupon labels are absolute multipliers around the filament's own
expect.equal("wide labels at 1.0", labels(settings{mode = "wide"}),
             "0.8 0.85 0.9 0.95 1 1.05 1.1 1.15 1.2")
expect.equal("wide labels at 0.9", labels(settings{mode = "wide", flow_mult = 0.9}),
             "0.7 0.75 0.8 0.85 0.9 0.95 1 1.05 1.1")
expect.equal("coarse labels at 0.9", labels(settings{flow_mult = 0.9}),
             "0.85 0.86 0.87 0.88 0.89 0.9 0.91 0.92 0.93 0.94 0.95")
expect.equal("fine labels at 1.0", labels(settings{mode = "fine"}),
             "0.96 0.965 0.97 0.975 0.98 0.985 0.99 0.995 1 "
             .. "1.005 1.01 1.015 1.02 1.025 1.03 1.035")

-- the reported range is the first and last coupon
local wide = gen.build(settings{mode = "wide"})
expect.near("wide lowest multiplier", wide.v_min, 0.8, 1e-9)
expect.near("wide highest multiplier", wide.v_max, 1.2, 1e-9)
local fine = gen.build(settings{mode = "fine"})
expect.near("fine lowest multiplier", fine.v_min, 0.96, 1e-9)
expect.near("fine highest multiplier", fine.v_max, 1.035, 1e-9)

-- every mode fits a 250 x 220 bed; none fits a 150 x 150 one
for _, mode in ipairs{"wide", "coarse", "fine"} do
    expect.equal(mode .. " fits 250x220", gen.build(settings{mode = mode}).fits, true)
    expect.equal(mode .. " fits 150x150",
                 gen.build(settings{mode = mode, bed_w = 150, bed_d = 150}).fits, false)
end

-- Speed keeps the fattest coupon under the filament's volumetric cap. Solid
-- fill is 0.48 wide and 0.2 high: bead area 0.2*0.48 - 0.2^2 + pi*0.2^2/4 =
-- 0.0874159 mm2. Coarse tops out at 1.05: 15 / 1.05 / 0.0874159 = 163 mm/s,
-- above the profile's 150. Wide tops out at 1.2: 15 / 1.2 / 0.0874159 = 142.99.
expect.equal("coarse speed", gen.build(settings{}).speed, 150)
expect.equal("wide speed", wide.speed, 142)

-- one G-code blob per layer, ten 0.2 mm layers under a 2 mm handle
expect.equal("wide layer count", #wide.layers, 10)
expect.near("wide handle height", wide.handle.height, 2.0, 1e-9)

--- Relative E per millimeter on each coupon's diagonal solid-fill lines in
--- one layer's G-code, keyed by coupon index.
local function fill_e_per_mm(gcode, pads)
    local sum_e, sum_d = {}, {}
    local x, y
    for line in gcode:gmatch("[^\n]+") do
        if line:sub(1, 3) == "G1 " then
            local nx = tonumber(line:match(" X(-?[%d.]+)")) or x
            local ny = tonumber(line:match(" Y(-?[%d.]+)")) or y
            local e = tonumber(line:match(" E(-?[%d.]+)"))
            if x and y and nx and ny and e and e > 0 then
                local dx, dy = nx - x, ny - y
                -- walls and border connections run along an axis; fill is diagonal
                if math.abs(dx) > 1 and math.abs(dy) > 1 then
                    local mx, my = (x + nx) / 2, (y + ny) / 2
                    for i, pad in ipairs(pads) do
                        if mx >= pad.x0 and mx <= pad.x0 + gen.PAD_W
                           and my >= pad.y0 and my <= pad.y0 + gen.PAD_H then
                            sum_e[i] = (sum_e[i] or 0) + e
                            sum_d[i] = (sum_d[i] or 0) + math.sqrt(dx * dx + dy * dy)
                        end
                    end
                end
            end
            x, y = nx, ny
        end
    end
    local out = {}
    for i in ipairs(pads) do
        out[i] = sum_e[i] and sum_e[i] / sum_d[i] or 0
    end
    return out
end

-- Each coupon extrudes its labeled multiple of the nominal amount. Nominal E
-- per mm for the 0.48 x 0.2 bead on 1.75 mm filament: 0.0874159 mm2 /
-- (pi * 0.875^2 = 2.4052819 mm2) = 0.0363433.
local NOMINAL_E_PER_MM = 0.0363433
for _, case in ipairs{
    {mode = "wide", want = {0.8, 0.85, 0.9, 0.95, 1.0, 1.05, 1.1, 1.15, 1.2}},
    {mode = "fine", want = {0.96, 0.965, 0.97, 0.975, 0.98, 0.985, 0.99, 0.995, 1.0,
                            1.005, 1.01, 1.015, 1.02, 1.025, 1.03, 1.035}},
} do
    local S = settings{mode = case.mode}
    local measured = fill_e_per_mm(gen.build(S).layers[7].gcode, gen.layout(S).pads)
    expect.equal(case.mode .. " coupon count", #measured, #case.want)
    for i, want in ipairs(case.want) do
        expect.near(case.mode .. " coupon " .. i .. " extrusion multiple",
                    (measured[i] or 0) / NOMINAL_E_PER_MM, want, 0.001)
    end
end

expect.finish()
