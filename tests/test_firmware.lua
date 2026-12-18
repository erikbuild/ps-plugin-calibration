-- ABOUTME: Unit tests for the firmware module: dialect detection from the printer
-- ABOUTME: model, per-dialect commands, and the firmware param PA Pattern declares.

-- Run from the repo root: lua tests/test_firmware.lua

local BUNDLE = "build.erik.calibration/"
package.path = BUNDLE .. "?.lua;tests/?.lua;" .. package.path
local expect = require("expect")
local firmware = require("firmware")

-- detect: the printer families whose Prusa profiles declare the prusabuddy flavor
for _, model in ipairs{
    "COREONE", "COREONEOAK", "COREONEL", "COREONE_INDX8T", "COREONEL_INDX8T",
    "MK4", "MK4S", "MK3.9", "MK3.9S", "XLIS", "XLP",
} do
    expect.equal("detect(" .. model .. ")", firmware.detect(model), "prusabuddy")
end

-- detect: every other model is marlin2, as is a model that only contains a
-- family name or could not be read at all
for _, model in ipairs{"MINI", "MK3.5", "MK3.5S", "MK3S", "MK2.5S", "ENDER3", "NOT_MK4", ""} do
    expect.equal("detect(" .. expect.show(model) .. ")", firmware.detect(model), "marlin2")
end
expect.equal("detect(nil)", firmware.detect(nil), "marlin2")

-- resolve: a dialect the dialog offers wins over detection
for _, flavor in ipairs{"marlin", "marlin2", "prusabuddy", "klipper", "rrf"} do
    expect.equal("resolve(" .. flavor .. ", COREONE_INDX8T)",
                 firmware.resolve(flavor, "COREONE_INDX8T"), flavor)
end

-- resolve: "auto", nothing, or anything unrecognised falls through to detection
for _, requested in ipairs{"auto", "", "KLIPPER", "bogus"} do
    expect.equal("resolve(" .. expect.show(requested) .. ", COREONE_INDX8T)",
                 firmware.resolve(requested, "COREONE_INDX8T"), "prusabuddy")
    expect.equal("resolve(" .. expect.show(requested) .. ", MINI)",
                 firmware.resolve(requested, "MINI"), "marlin2")
end
expect.equal("resolve(nil, COREONE_INDX8T)", firmware.resolve(nil, "COREONE_INDX8T"), "prusabuddy")

-- auto on a CORE One L sets pressure advance with the Buddy-native command
expect.equal("pressure advance command for auto on COREONEL",
             firmware.set_pressure_advance(firmware.resolve("auto", "COREONEL"), 0.02),
             "M572 S0.02")

-- set_pressure_advance: one command per dialect
for _, case in ipairs{
    {"marlin", 0.05, "M900 K0.05"},
    {"marlin2", 0.0005, "M900 K0.0005"},
    {"prusabuddy", 0.02, "M572 S0.02"},
    {"prusabuddy", 0, "M572 S0"},
    {"klipper", 0.045, "SET_PRESSURE_ADVANCE ADVANCE=0.045"},
    {"rrf", 0.1, "M572 D0 S0.1"},
    {"repetier", 0.08, "M233 X0.08 Y0.08"},
} do
    local flavor, k, want = case[1], case[2], case[3]
    expect.equal("set_pressure_advance(" .. flavor .. ", " .. k .. ")",
                 firmware.set_pressure_advance(flavor, k), want)
end

-- set_pressure_advance: dialects without an equivalent return nil
for _, flavor in ipairs{"mach3", "machinekit"} do
    expect.equal("set_pressure_advance(" .. flavor .. ", 0.05)",
                 firmware.set_pressure_advance(flavor, 0.05), nil)
end

-- set_temperature: whole degrees, in the dialect's own command
for _, case in ipairs{
    {"marlin2", 215, "M104 S215"},
    {"prusabuddy", 254.6, "M104 S255"},
    {"klipper", 200.4, "M104 S200"},
    {"rrf", 230, "G10 S230"},
    {"mach3", 210, "M104 P210"},
    {"machinekit", 210, "M104 P210"},
} do
    local flavor, celsius, want = case[1], case[2], case[3]
    expect.equal("set_temperature(" .. flavor .. ", " .. celsius .. ")",
                 firmware.set_temperature(flavor, celsius), want)
end

-- PA Pattern writes its firmware param literally (`require` is unavailable at
-- scan time); it must stay identical to firmware.PARAM
local plugin = {}
assert(loadfile(BUNDLE .. "pa_pattern.lua", "t", plugin))()
local declared
for _, param in ipairs(plugin.info.params) do
    if param.name == "firmware" then declared = param end
end
expect.equal("pa_pattern declares a firmware param", declared ~= nil, true)
declared = declared or {}
for key, value in pairs(firmware.PARAM) do
    expect.equal("pa_pattern firmware param " .. key, declared[key], value)
end
for key, value in pairs(declared) do
    expect.equal("firmware.PARAM " .. key, firmware.PARAM[key], value)
end

expect.finish()
