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

-- Bound on hyper, not ctrl: ctrl+1/2/3 are held by another process, so those
-- could only be caught with an event tap, and macOS Secure Input (any focused
-- password field) silently starves every tap system-wide. The keyboard firmware
-- rewrites ctrl+digit to hyper+digit so the physical shortcut is unchanged.
for key, name in pairs(apps) do
    hs.hotkey.bind(hyper, key, function() hs.application.launchOrFocus(name) end)
end

hs.hotkey.bind(hyper, 'f13', warpMouseToWindowCenter)
hs.hotkey.bind(hyper, 'f14', function() warpMouseToScreen(1) end)
hs.hotkey.bind(hyper, 'f15', function() warpMouseToScreen(2) end)
hs.hotkey.bind(hyper, 'f16', function() warpMouseToScreen(3) end)
