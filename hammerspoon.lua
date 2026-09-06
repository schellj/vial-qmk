hs.allowAppleScript(true)
hs.ipc.cliInstall()

local hyper = {'cmd', 'alt', 'ctrl', 'shift'}

local function warpMouseToWindowCenter()
    local win = hs.window.focusedWindow()
    local target = win and win:frame().center or hs.screen.mainScreen():frame().center
    hs.mouse.absolutePosition(target)
end

-- Screens are ordered left to right by position, so the bindings stay stable
-- across reboots and cable swaps.
local function screensLeftToRight()
    local screens = hs.screen.allScreens()
    table.sort(screens, function(a, b) return a:frame().x < b:frame().x end)
    return screens
end

local function warpMouseToScreen(index)
    local screen = screensLeftToRight()[index]
    if screen then
        hs.mouse.absolutePosition(screen:frame().center)
    end
end

-- iTerm2's bundle is named "iTerm", not "iTerm2".
local apps = {
    ['1'] = 'iTerm',
    ['2'] = 'Google Chrome',
    ['3'] = 'Firefox',
    ['4'] = 'Safari',
    ['7'] = '1Password',
    ['8'] = 'Bitwarden',
    ['9'] = 'Slack',
    ['0'] = 'Finder',
}

-- Prefer hs.hotkey: it uses Carbon registration, which keeps working while
-- macOS Secure Input is on (any focused password field enables it, and that
-- silently starves every keyboard event tap). Some combinations cannot be
-- registered because another process already holds them, so those fall back to
-- a tap.
local tapFallback = {}

for key, name in pairs(apps) do
    local launch = function() hs.application.launchOrFocus(name) end
    if not hs.hotkey.new({'ctrl'}, key, launch):enable() then
        tapFallback[hs.keycodes.map[key]] = launch
    end
end

-- Global so the tap is not garbage collected.
appLauncherTap = hs.eventtap.new({hs.eventtap.event.types.keyDown}, function(event)
    if not event:getFlags():containExactly({'ctrl'}) then
        return false
    end
    local launch = tapFallback[event:getKeyCode()]
    if not launch then
        return false
    end
    launch()
    return true
end)
appLauncherTap:start()

hs.hotkey.bind(hyper, 'f13', warpMouseToWindowCenter)
hs.hotkey.bind(hyper, 'f14', function() warpMouseToScreen(1) end)
hs.hotkey.bind(hyper, 'f15', function() warpMouseToScreen(2) end)
hs.hotkey.bind(hyper, 'f16', function() warpMouseToScreen(3) end)
