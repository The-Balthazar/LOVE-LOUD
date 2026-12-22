local utf8 = require'utf8'

local textField = {}
local focused, blinkTimer

-- Cuts characters from the start of text that's too wide, so the end stays visible.
function textField.fitText(text, width)
    local font, start = love.graphics.getFont(), #text+1
    while start>1 do
        local previous = utf8.offset(text, -1, start)
        if font:getWidth(text:sub(previous))>width then break end
        start = previous
    end
    return text:sub(start)
end

local function refresh(self)
    -- Leaves room for what the button draws beside the text (icon or outline padding), and for the cursor.
    local value = textField.fitText(self.value, self.widthBase-(self.icon and self.heightBase or 18)-8)
    if self==focused then
        blinkTimer = love.timer.getTime()
        self.text = {{1,1,1}, value, {1,1,1,1}, '|'}
    else
        self.text = value~='' and value or self.placeholder
    end
end

local function setValue(value)
    focused.value = value
    refresh(focused)
    focused:onChange()
end

local function setFocus(field)
    local previous = focused
    focused = field
    if previous then refresh(previous) end
    if focused then refresh(focused) end
    love.keyboard.setTextInput(focused~=nil)
    love.keyboard.setKeyRepeat(focused~=nil)
end

-- A button that can be typed in. UI modes with one need the keypressed, textinput, and mousepressed functions below.
function textField.new(self)
    self.value = self.value or ''
    self.onPress = setFocus
    self.update = function(self)
        if self==focused then
            self.text[3][4] = math.floor((love.timer.getTime()-blinkTimer-1)%2)
        end
    end
    refresh(self)
    return require'ui.elements.button'(self)
end

function textField.mousepressed()
    if focused then setFocus(nil) end
end

function textField.keypressed(UI, key)
    if not focused then return end
    local ctrl = love.keyboard.isDown('lgui', 'lctrl', 'rctrl')
    local value = focused.value
    if key=='escape' or key=='return' or key=='kpenter' then
        setFocus(nil)
    elseif key=='backspace' and value~='' then
        local cut = ctrl and (value:find' +[^ ]*$' or 1) or utf8.offset(value, -1)
        setValue(value:sub(1, cut-1))
    elseif key=='v' and ctrl then
        setValue(value..(love.system.getClipboardText() or ''):gsub('%c+', ' '))
    end
    return true
end

function textField.textinput(UI, text)
    if focused then
        setValue(focused.value..text)
    end
end

return textField
