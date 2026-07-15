local HttpService = game:GetService("HttpService")
local Theme = rawget(_G, "ReGui_Theme")
if not Theme then
    local ok, result = pcall(function()
        return require(script.Parent:WaitForChild("ReGui_Theme"))
    end)
    if ok then
        Theme = result
    end
end
if not Theme then
    error("ReGui_Theme is not loaded")
end

local function deepCopy(value)
    if type(value) ~= "table" then
        return value
    end
    local result = {}
    for key, item in pairs(value) do
        result[key] = deepCopy(item)
    end
    return result
end

local Config = {}
Config.__index = Config
Config.Folder = "ReGuiConfigs"
Config.Profile = "default"
Config.Registry = {}
Config.Memory = {}
Config.PendingValues = {}
Config.LastLoadedData = nil
Config.AutoLoadEnabled = true
Config.AutoLoadProfile = "default"
Config.AutoLoadSilent = true
Config.AutoLoadAttempted = false
Config.Validators = {}
Config.Migrations = {}
Config.History = {}
Config.MaxHistory = 25
Config.Hooks = {
    BeforeSave = {},
    AfterSave = {},
    BeforeLoad = {},
    AfterLoad = {},
}

local canWrite = typeof(writefile) == "function"
local canRead = typeof(readfile) == "function"
local canIsFile = typeof(isfile) == "function"
local canMakeFolder = typeof(makefolder) == "function"
local canIsFolder = typeof(isfolder) == "function"
local canDelete = typeof(delfile) == "function"

local function configPath(profile)
    return Config.Folder .. "/" .. tostring(profile or Config.Profile) .. ".json"
end

local function fireHooks(list, ...)
    for _, callback in ipairs(list) do
        local ok, err = pcall(callback, ...)
        if not ok then
            warn("[ReGui Config Hook]", err)
        end
    end
end

function Config:SetFolder(folder)
    if type(folder) == "string" and folder ~= "" then
        self.Folder = folder
    end
end

function Config:SetProfile(profile)
    if type(profile) == "string" and profile ~= "" then
        self.Profile = profile
    end
end

function Config:On(eventName, callback)
    local list = self.Hooks[eventName]
    if not list or typeof(callback) ~= "function" then
        return function() end
    end
    table.insert(list, callback)
    return function()
        for index, stored in ipairs(list) do
            if stored == callback then
                table.remove(list, index)
                break
            end
        end
    end
end

function Config:Register(flag, getter, setter, meta)
    if type(flag) ~= "string" or flag == "" then
        return false
    end
    self.Registry[flag] = {
        Get = getter,
        Set = setter,
        Meta = meta or {},
    }
    if self.PendingValues[flag] ~= nil and typeof(setter) == "function" then
        pcall(setter, self.PendingValues[flag], true)
    end
    return true
end

function Config:Unregister(flag)
    self.Registry[flag] = nil
end

function Config:RegisterValidator(flag, validator)
    if type(flag) ~= "string" or typeof(validator) ~= "function" then
        return false
    end
    self.Validators[flag] = validator
    return true
end

function Config:RegisterMigration(version, callback)
    if type(version) ~= "number" or typeof(callback) ~= "function" then
        return false
    end
    self.Migrations[version] = callback
    return true
end

function Config:Validate(flag, value)
    local validator = self.Validators[flag]
    if validator then
        local ok, result, message = pcall(validator, value)
        if not ok then
            return false, tostring(result)
        end
        if result == false then
            return false, message or "Validation failed"
        end
        return true
    end
    local item = self.Registry[flag]
    local meta = item and item.Meta
    if meta and meta.type then
        if meta.type == "number" then return type(value) == "number", "Expected number" end
        if meta.type == "boolean" then return type(value) == "boolean", "Expected boolean" end
        if meta.type == "string" then return type(value) == "string", "Expected string" end
        if meta.type == "table" then return type(value) == "table", "Expected table" end
        if meta.type == "color" then return type(value) == "table" or typeof(value) == "Color3", "Expected color" end
    end
    return true
end

function Config:PushHistory(data)
    table.insert(self.History, 1, deepCopy(data))
    while #self.History > self.MaxHistory do
        table.remove(self.History)
    end
end

function Config:Undo(silent)
    local snapshot = table.remove(self.History, 1)
    if not snapshot then
        return false, "History is empty"
    end
    return self:Apply(snapshot, silent)
end

function Config:Bind(flag, default)
    local value = default
    self:Register(flag, function()
        return value
    end, function(newValue)
        value = newValue
    end, { default = default, type = type(default) })
    return function(newValue)
        if newValue ~= nil then
            value = newValue
        end
        return value
    end
end

function Config:ListProfiles()
    local profiles = {}
    local seen = {}
    for profile in pairs(self.Memory) do
        seen[profile] = true
        table.insert(profiles, profile)
    end
    if typeof(listfiles) == "function" then
        local ok, files = pcall(listfiles, self.Folder)
        if ok then
            for _, file in ipairs(files) do
                local name = tostring(file):match("([^/\\]+)%.json$")
                if name and not seen[name] then
                    seen[name] = true
                    table.insert(profiles, name)
                end
            end
        end
    end
    table.sort(profiles)
    return profiles
end

function Config:Get(flag)
    local item = self.Registry[flag]
    if not item or typeof(item.Get) ~= "function" then
        return nil
    end
    local ok, value = pcall(item.Get)
    if ok then
        return value
    end
    return nil
end

function Config:Set(flag, value, silent)
    local item = self.Registry[flag]
    if not item or typeof(item.Set) ~= "function" then
        return false, "Flag not registered"
    end
    local valid, message = self:Validate(flag, value)
    if not valid then
        return false, message
    end
    local ok, err = pcall(item.Set, value, silent == true)
    if not ok then
        return false, tostring(err)
    end
    return true
end

function Config:Collect()
    local data = {
        version = 1,
        savedAt = os.time(),
        values = {},
        theme = Theme:Serialize(),
    }
    for flag, item in pairs(self.Registry) do
        if typeof(item.Get) == "function" then
            local ok, value = pcall(item.Get)
            if ok then
                data.values[flag] = value
            end
        end
    end
    return data
end

function Config:Apply(data, silent)
    if type(data) ~= "table" then
        return false, "Config data is not table"
    end
    for version, migration in pairs(self.Migrations) do
        if (data.version or 0) < version then
            local ok, migrated = pcall(migration, data)
            if ok and type(migrated) == "table" then
                data = migrated
            end
        end
    end
    self.LastLoadedData = data
    self:PushHistory(self:Collect())
    if type(data.theme) == "table" then
        Theme:LoadSerialized(data.theme)
    end
    local values = data.values or data
    if type(values) ~= "table" then
        return false, "Config values are missing"
    end
    local errors = {}
    for flag, value in pairs(values) do
        self.PendingValues[flag] = value
        local ok, message = self:Set(flag, value, silent)
        if not ok then
            errors[flag] = message
        end
    end
    if next(errors) then
        return false, errors
    end
    return true, "Applied"
end

function Config:Save(profile)
    profile = profile or self.Profile
    fireHooks(self.Hooks.BeforeSave, profile)

    local data = self:Collect()
    local encoded = HttpService:JSONEncode(data)

    if canWrite then
        if canMakeFolder and (not canIsFolder or not isfolder(self.Folder)) then
            pcall(makefolder, self.Folder)
        end
        local ok, err = pcall(writefile, configPath(profile), encoded)
        if not ok then
            return false, tostring(err)
        end
    else
        self.Memory[profile] = encoded
    end

    fireHooks(self.Hooks.AfterSave, profile, data)
    return true, "Saved: " .. tostring(profile)
end

function Config:Load(profile, silent)
    profile = profile or self.Profile
    fireHooks(self.Hooks.BeforeLoad, profile)

    local encoded
    if canRead and canIsFile and isfile(configPath(profile)) then
        local ok, result = pcall(readfile, configPath(profile))
        if not ok then
            return false, tostring(result)
        end
        encoded = result
    else
        encoded = self.Memory[profile]
    end

    if not encoded then
        return false, "Config not found: " .. tostring(profile)
    end

    local ok, decoded = pcall(function()
        return HttpService:JSONDecode(encoded)
    end)
    if not ok then
        return false, "Invalid config JSON"
    end

    local applied, message = self:Apply(decoded, silent)
    fireHooks(self.Hooks.AfterLoad, profile, decoded)
    return applied, message
end

function Config:Delete(profile)
    profile = profile or self.Profile
    self.Memory[profile] = nil

    if canDelete and canIsFile and isfile(configPath(profile)) then
        local ok, err = pcall(delfile, configPath(profile))
        if not ok then
            return false, tostring(err)
        end
    end

    return true, "Deleted: " .. tostring(profile)
end

function Config:Export()
    return HttpService:JSONEncode(self:Collect())
end

function Config:Import(json, silent)
    local ok, decoded = pcall(function()
        return HttpService:JSONDecode(json)
    end)
    if not ok then
        return false, "Invalid JSON"
    end
    return self:Apply(decoded, silent)
end

function Config:Reset(silent)
    for flag, item in pairs(self.Registry) do
        local meta = item.Meta or {}
        if meta.default ~= nil then
            self:Set(flag, deepCopy(meta.default), silent)
        end
    end
end

function Config:Diff(data)
    local current = self:Collect().values
    local incoming = type(data) == "table" and (data.values or data) or {}
    local diff = { changed = {}, missing = {}, extra = {} }

    for flag, value in pairs(current) do
        if incoming[flag] == nil then
            diff.missing[flag] = value
        elseif incoming[flag] ~= value then
            diff.changed[flag] = { current = value, incoming = incoming[flag] }
        end
    end
    for flag, value in pairs(incoming) do
        if current[flag] == nil then
            diff.extra[flag] = value
        end
    end

    return diff
end

function Config:SetAutoLoad(enabled, profile, silent)
    self.AutoLoadEnabled = enabled == true
    if type(profile) == "string" and profile ~= "" then
        if self.AutoLoadProfile ~= profile then
            self.AutoLoadAttempted = false
        end
        self.AutoLoadProfile = profile
        self.Profile = profile
    end
    if silent ~= nil then
        self.AutoLoadSilent = silent == true
    end
end

function Config:AutoLoad(profile, silent)
    profile = profile or self.AutoLoadProfile or self.Profile
    self.AutoLoadAttempted = true
    self:SetProfile(profile)
    return self:Load(profile, silent == nil and self.AutoLoadSilent or silent)
end

function Config:TryAutoLoad()
    if not self.AutoLoadEnabled or self.AutoLoadAttempted then
        return false, "AutoLoad skipped"
    end
    return self:AutoLoad(self.AutoLoadProfile, self.AutoLoadSilent)
end

_G.ReGui_ConfigManager = Config
task.defer(function()
    Config:TryAutoLoad()
end)
return Config
