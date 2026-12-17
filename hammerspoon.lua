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

local imprintVendorID = 0x4359
local imprintProductID = 0

-- The keyboard firmware applies its own pointer acceleration, so macOS's must be
-- off. The property is per device and resets on every reconnect.
local function disableImprintPointerAcceleration()
    hs.task.new('/usr/bin/hidutil', nil, {
        'property',
        '--matching', string.format('{"VendorID":%d,"ProductID":%d}', imprintVendorID, imprintProductID),
        '--set', '{"HIDMouseAcceleration":-1,"HIDUseLinearScalingMouseAcceleration":1}',
    }):start()
end

disableImprintPointerAcceleration()

-- The HID services appear a moment after the USB device does.
imprintUsbWatcher = hs.usb.watcher.new(function(event)
    if event.eventType == 'added' and event.vendorID == imprintVendorID and event.productID == imprintProductID then
        hs.timer.doAfter(2, disableImprintPointerAcceleration)
    end
end)
imprintUsbWatcher:start()

-- macOS's scroll curve cannot be turned off per device; it ramps each wheel tick
-- from a fraction of a line up to several. The firmware sends one tick per event
-- and does its own acceleration, so every wheel event becomes exactly one line.
-- Trackpad scrolls are continuous and pass through untouched. This also affects
-- any other wheel mouse, since a tap cannot tell which device an event came from.
local scrollPixelsPerLine = 10

local function oneLineScroll(e, lineProp, fixedProp, pointProp)
    local delta = e:getProperty(fixedProp)
    local line = delta > 0 and 1 or (delta < 0 and -1 or 0)
    e:setProperty(lineProp, line)
    e:setProperty(fixedProp, line)
    e:setProperty(pointProp, line * scrollPixelsPerLine)
end

local scrollProps = hs.eventtap.event.properties
wheelScrollTap = hs.eventtap.new({ hs.eventtap.event.types.scrollWheel }, function(e)
    if e:getProperty(scrollProps.scrollWheelEventIsContinuous) ~= 0 then
        return false
    end
    oneLineScroll(e, scrollProps.scrollWheelEventDeltaAxis1, scrollProps.scrollWheelEventFixedPtDeltaAxis1, scrollProps.scrollWheelEventPointDeltaAxis1)
    oneLineScroll(e, scrollProps.scrollWheelEventDeltaAxis2, scrollProps.scrollWheelEventFixedPtDeltaAxis2, scrollProps.scrollWheelEventPointDeltaAxis2)
    return false
end)
wheelScrollTap:start()

-- macOS disables a tap whose callback is ever too slow.
wheelScrollTapWatchdog = hs.timer.doEvery(5, function()
    if not wheelScrollTap:isEnabled() then
        wheelScrollTap:start()
    end
end)

hs.hotkey.bind(hyper, 'f13', warpMouseToWindowCenter)
hs.hotkey.bind(hyper, 'f14', function() warpMouseToScreen(1) end)
hs.hotkey.bind(hyper, 'f15', function() warpMouseToScreen(2) end)
hs.hotkey.bind(hyper, 'f16', function() warpMouseToScreen(3) end)
