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
local gamePath = '' -- Full path to the game folder, ending with a slash.

local function findGameExe()
    for _, path in ipairs{'bin/SupremeCommander.exe', 'bin/ForgedAlliance.exe'} do
        if love.filesystem.getInfo(gameMount..'/'..path, 'file') then return path end
    end
end

function getGameInstall()
    return findGameExe(), gamePath
end

local function isFullPath(path)
    return path:find'^%a:/' or path:find'^/'
end

-- Sets the executable to launch instead of the game exe, or resets it when called without a path.
function setLaunchExe(path)
    local feedback = love.thread.getChannel'log'
    if path then
        path = path:gsub('\\', '/')
        if path:sub(1, #gamePath):lower()==gamePath:lower() then
            path = path:sub(#gamePath+1) -- Relative to the game folder, so it's still valid if the game moves.
        end
        local problem = path:find'^//' and 'network paths can\'t be used: '..path
            or path:find'[\128-\255]' and 'its path has special characters: '..path
            or isFullPath(path) and gamePath:find'[\128-\255]' and 'the game folder has special characters: '..gamePath
        if problem then
            feedback:push{{0.7, 0, 0.3}, 'Can\'t launch that executable: ', {1,1,1}, problem, '\n'}
            return
        end
    end
    userConfig.launchExe = path
    saveUserConfig()
    feedback:push{{0.8, 0.8, 0.8}, 'Launch executable set to ', path and path:match'[^/]*$' or 'the default game exe', '\n'}
end

-- Returns the arguments for osCall. The game reads /log relative to the working folder, and /init relative to its exe.
function getLaunchCommand()
    local exe = userConfig.launchExe
    local extraArgs = userConfig.launchArgs and ' '..userConfig.launchArgs or ''
    if not exe then
        return findGameExe(), '/log "LOUD\\bin\\LOUD.log" /init "..\\LOUD\\bin\\LoudDataPath.lua"'..extraArgs, gameFolder
    end
    local folder, name = exe:match'^(.-)([^/]*)$'
    local pathToGame = gamePath
    if not isFullPath(exe) then
        pathToGame = folder:gsub('[^/]+', '..')
        folder = gameFolder..'/'..folder
    end
    local loudBin = pathToGame:gsub('/', '\\')..'LOUD\\bin\\'
    return './'..name, ('/log "%sLOUD.log" /init "%sLoudDataPath.lua"'):format(loudBin, loudBin)..extraArgs, folder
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

    gamePath = folder:gsub('\\', '/')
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
