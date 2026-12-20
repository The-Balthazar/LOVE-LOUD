local launcherVersion = {}

function launcherVersion.parse(text)
    local tag, major, minor, patch = (text or ''):match'^(v(%d+)%.(%d+)%.(%d+))%s*$'
    if tag then
        return {tonumber(major), tonumber(minor), tonumber(patch), tag = tag}
    end
end

function launcherVersion.read(directory)
    local path = (directory and directory..'/' or '')..'launcher-version'
    return launcherVersion.parse(love.filesystem.read('string', path))
end

function launcherVersion.isNewer(candidate, current)
    if not candidate then return false end
    for i=1,3 do
        if candidate[i]~=current[i] then
            return candidate[i]>current[i]
        end
    end
    return false
end

return launcherVersion
