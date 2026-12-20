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

function loadUpdatedLauncher(arg, argUnparsed)
    local launcherVersion = require'utils.launcherVersion'
    local bundledVersion = launcherVersion.read()
    if not bundledVersion or not love.filesystem.mount('loud.love', '') then return end

    -- A cache without version metadata falls through to the bundled version.
    if not launcherVersion.isNewer(launcherVersion.read(), bundledVersion) then
        assert(love.filesystem.unmount('loud.love'), 'Could not unmount the outdated launcher update.')
        return
    end

    -- LuaJIT's FFI must stay loaded when reinitializing the same Lua state.
    for moduleName in pairs(package.loaded) do
        if moduleName~='ffi' then package.loaded[moduleName] = nil end
    end
    love.conf = nil
    love.init()
    love.load(arg, argUnparsed, true)
    return true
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
