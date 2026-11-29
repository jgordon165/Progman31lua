-- Full screen (needs PROGMAN31LUA_DATA): F11 and Alt+Enter are the host's
-- keys, so Program Manager never sees them; the full-screen scale rule. (Headless, so the window itself
-- doesn't change: an Xvfb run checks that by hand.)

local opts = ...
local failures = 0
local function check(name, cond, msg)
    if not cond then
        failures = failures + 1
        host.log("FAIL " .. name .. (msg and (": " .. msg) or ""))
    else
        host.log("ok   " .. name)
    end
end

local boot = require("boot")
check("1:1 at 1920x1080", boot.screenScale(1920, 1080, {}, true) == 1)
check("2x at 2560x1440", boot.screenScale(2560, 1440, {}, true) == 2)
check("3x at 3840x2160", boot.screenScale(3840, 2160, {}, true) == 3)
check("1 in a window", boot.screenScale(2560, 1440, {}, false) == 1)
check("--scale wins", boot.screenScale(3840, 2160, {scale = "2"}, true) == 2)

local seen = {}
opts.script = {
    {at = 2500, fn = function(user)
        -- watch the key messages Program Manager gets
        seen.keys = {}
        local orig = user.translateInput
        user.translateInput = function(ev)
            local m = orig(ev)
            if m and (m.msg == 0x100 or m.msg == 0x104) then seen.keys[#seen.keys + 1] = m.wp end
            return m
        end
    end},
    {at = 2600, ev = {"key", 0x7A, 1, 0, 87}}, {at = 2620, ev = {"key", 0x7A, 0, 0, 87}},
    {at = 2800, ev = {"key", 0x12, 1, 0, 56}}, {at = 2820, ev = {"key", 0x0D, 1, 0, 28}},
    {at = 2840, ev = {"key", 0x0D, 0, 0, 28}}, {at = 2860, ev = {"key", 0x12, 0, 0, 56}},
}
opts["exit-after"] = 3800
opts["no-logo"] = true
local ok, err = pcall(boot.run, opts)
if not ok and not (type(err) == "table" and err.quit) then error(err, 0) end

local keys = {}
for _, k in ipairs(seen.keys or {}) do keys[#keys + 1] = ("0x%02X"):format(k) end
local got = table.concat(keys, " ")
check("F11 isn't passed on", not got:find("0x7A"), got)
check("Alt+Enter's Enter isn't passed on", not got:find("0x0D"), got)
host.log(failures == 0 and "fullscreen: all passed" or ("fullscreen: " .. failures .. " failed"))
return failures == 0 and 0 or 1
