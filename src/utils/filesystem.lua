function loadSaveFileData(filename)
    if not love.filesystem.getInfo(filename) then return end
    local saveData, message = love.filesystem.read( "string", filename)
    if 'string' == type(saveData) and saveData:find'^return %{' then
        local success, data = pcall(setfenv(loadstring(saveData, "saveData"), {}))
        if success then return data else return print(data) end
    end
end

function saveFileData(filename, saveData)
    love.filesystem.write(filename, table.serialize(saveData))
end

function saveUserConfig()
    if not userConfig then return end
    saveFileData('userConfig', userConfig)
end

local gameMount = 'SCFA'
local gameFolder = '.' -- Relative to the launcher, because os.execute can't handle every character a full path might contain.

local function findGameExe()
    for _, path in ipairs{'bin/SupremeCommander.exe', 'bin/ForgedAlliance.exe'} do
        if love.filesystem.getInfo(gameMount..'/'..path, 'file') then return path end
    end
end

function getGameInstall()
    return findGameExe(), gameFolder
end

-- Mounts the game folder as SCFA. The launcher can be in the game folder, or in a folder directly inside it.
function mountGameFolder()
    local function mount(path, permissions)
        return love.filesystem.mountFullPath(path, gameMount, permissions, true)
    end
    local launcherPath = love.filesystem.getSourceBaseDirectory():gsub('[/\\]$', '')..'/'
    local parentPath = launcherPath:match'^(.*[/\\])[^/\\]+[/\\]$'

    local folder = launcherPath
    for _, path in ipairs{launcherPath, parentPath} do
        if mount(path, 'read') then
            local exe = findGameExe()
            if not love.filesystem.unmountFullPath(path) then
                return false, 'Could not unmount game folder after checking for the executable: '..path
            end
            if exe then
                folder = path
                gameFolder = path==parentPath and '..' or '.'
                break
            end
        end
    end

    if not mount(folder, 'readwrite') then
        return false, 'Could not mount game folder with write permissions: '..folder
    end
    return true
end

function loadUpdatedLauncher(arg, argUnparsed)
    local feedback = love.thread.getChannel'log'
    if love.filesystem.getInfo'loud.love' and love.filesystem.mount('loud.love', '') then
        -- LuaJIT's FFI must stay loaded when reinitializing the same Lua state.
        for moduleName in pairs(package.loaded) do
            if moduleName~='ffi' then package.loaded[moduleName] = nil end
        end
        love.conf = nil
        love.init()
        love.load(arg, argUnparsed, true)
        return true
    end
end

function forEachFile(path, fun)
    if not (path and fun) then return end
    for i, name in ipairs(love.filesystem.getDirectoryItems(path)) do
        local thisPath = path..'/'..name
        local info = love.filesystem.getInfo(thisPath)
        if info.type=='directory' then
            fun(thisPath)
            forEachFile(thisPath, fun)
        else
            fun(path, name)
        end
    end
end

function findMapScenarioLua(path)
    if not path then return end
    for i, name in ipairs(love.filesystem.getDirectoryItems(path)) do
        if name:match'_scenario.lua$' then
            return path..'/'..name
        end
    end
end
