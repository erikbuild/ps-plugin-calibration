-- ABOUTME: Assertion helpers shared by the test scripts: record comparisons,
-- ABOUTME: then print the failures and exit non-zero if there were any.

local M = {}

local checks, failures = 0, {}

function M.show(v)
    if type(v) == "string" then return string.format("%q", v) end
    return tostring(v)
end

--- Record one exact comparison; failures are listed by M.finish.
function M.equal(what, actual, expected)
    checks = checks + 1
    if actual ~= expected then
        table.insert(failures, string.format("%s: expected %s, got %s",
                                             what, M.show(expected), M.show(actual)))
    end
end

--- Record one numeric comparison within an absolute tolerance.
function M.near(what, actual, expected, tolerance)
    checks = checks + 1
    if type(actual) ~= "number" or math.abs(actual - expected) > tolerance then
        table.insert(failures, string.format("%s: expected %s within %s, got %s",
                                             what, M.show(expected), M.show(tolerance),
                                             M.show(actual)))
    end
end

--- Print the outcome and exit non-zero when any comparison failed.
function M.finish()
    if #failures > 0 then
        for _, failure in ipairs(failures) do print("FAIL " .. failure) end
        print(string.format("%d of %d checks failed", #failures, checks))
        os.exit(1)
    end
    print(string.format("ok: %d checks", checks))
end

return M
