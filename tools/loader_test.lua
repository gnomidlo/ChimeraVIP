-- Exercise both first-install entry points without a Mudlet profile or network.
local function real_read(path)
    local file = assert(io.open(path, "rb"))
    local data = assert(file:read("*a"))
    assert(file:close())
    return data
end

local loader = assert(loadfile("loader.lua"))
local package_script = assert(loadstring(assert(real_read("packages/ChimeraVIP.xml"):match("<!%[CDATA%[(.-)%]%]>"))))
chimera_vip = {}
local hash = dofile("src/core/hash.lua")
local sha = string.rep("a", 40)
local raw = "https://raw.githubusercontent.com/gnomidlo/ChimeraVIP/" .. sha .. "/"
local commit_url = "https://api.github.com/repos/gnomidlo/ChimeraVIP/commits/main"
local paths = {"loader.lua", "src/init.lua", "src/info.lua"}
local payload = {
    ["loader.lua"] = "return true\n",
    ["src/init.lua"] = "return 1\n",
    ["src/info.lua"] = "return 2\n",
}
local manifest_parts = {"return {name='ChimeraVIP', version='0.213', schema=2, files={"}
for _, rel in ipairs(paths) do manifest_parts[#manifest_parts + 1] = string.format("%q,", rel) end
manifest_parts[#manifest_parts + 1] = "}, file_meta={"
for _, rel in ipairs(paths) do
    manifest_parts[#manifest_parts + 1] = string.format("[%q]={size=%d, hash=%q},", rel, #payload[rel], hash.blob(payload[rel]))
end
manifest_parts[#manifest_parts + 1] = "}}"
local manifest = table.concat(manifest_parts)

local function fixture()
    local F = {
        root = "/fake profile/ChimeraVIP",
        files = {}, downloads = {}, moves = {}, messages = {}, starts = 0,
        handlers = {}, timers = {}, serial = 0, directories = {["/"] = true, ["/fake profile"] = true},
    }
    local function id()
        F.serial = F.serial + 1
        return F.serial
    end
    chimera_vip = {}
    package.loaded.lfs = {
        attributes = function(path, field)
            local mode = F.directories[path] and "directory" or (F.files[path] and "file")
            return mode and (field and mode or {mode = mode})
        end,
        mkdir = function(path)
            local parent = path:match("^(.*)/[^/]+$")
            if not F.directories[parent] then return nil, "missing parent" end
            if F.directories[path] or F.files[path] then return nil, "already exists" end
            F.directories[path] = true
            return true
        end,
    }
    function getMudletHomeDir() return "/fake profile" end
    function cecho(message) F.messages[#F.messages + 1] = message end
    function downloadFile(path, url) F.downloads[#F.downloads + 1] = {path = path, url = url} end
    function registerAnonymousEventHandler(event, fn)
        local handle = id()
        F.handlers[handle] = {event = event, fn = fn}
        return handle
    end
    function killAnonymousEventHandler(handle) F.handlers[handle] = nil end
    function tempTimer(delay, fn)
        local handle = id()
        F.timers[handle] = {delay = delay, fn = fn}
        return handle
    end
    function killTimer(handle) F.timers[handle] = nil end
    function F:fire(delay)
        for handle, timer in pairs(self.timers) do
            if timer.delay == delay then
                self.timers[handle] = nil
                timer.fn()
                return true
            end
        end
    end
    function F:emit(event, ...)
        local callbacks = {}
        for _, handler in pairs(self.handlers) do
            if handler.event == event then callbacks[#callbacks + 1] = handler.fn end
        end
        for _, fn in ipairs(callbacks) do fn(event, ...) end
    end
    function F:finish(start)
        local index = start or 1
        while index <= #self.downloads do
            local request = self.downloads[index]
            if request.url == commit_url then
                self.files[request.path] = "commit fixture"
            else
                assert(request.url:sub(1, #raw) == raw, "request not pinned to resolved commit")
                local rel = request.url:sub(#raw + 1)
                self.files[request.path] = assert(rel == "manifest.lua" and (self.manifest or manifest)
                    or (self.payload or payload)[rel], "unknown payload")
            end
            self:emit("sysDownloadDone", request.path)
            index = index + 1
        end
    end
    yajl = {to_value = function(data)
        assert(data == "commit fixture")
        return {sha = sha}
    end}
    io.open = function(path, mode)
        if mode == "rb" and F.files[path] then
            return {read = function() return F.files[path] end, close = function() return true end}
        elseif mode == "wb" then
            return {
                write = function(_, data) F.files[path] = data; return true end,
                close = function() return true end,
            }
        end
        return nil, "missing file"
    end
    os.remove = function(path) F.files[path] = nil; return true end
    os.rename = function(from, to)
        if F.reject and F.reject(from, to) then return nil, "simulated write failure" end
        if not F.files[from] or F.files[to] then return nil, "invalid move" end
        F.moves[#F.moves + 1] = {from = from, to = to}
        F.files[to], F.files[from] = F.files[from], nil
        return true
    end
    dofile = function(path)
        assert(path == F.root .. "/src/init.lua")
        F.starts = F.starts + 1
        if F.start_error then error("simulated runtime error") end
    end
    return F
end

local F = fixture()
F.payload = {['loader.lua'] = payload['loader.lua'], ['src/init.lua'] = payload['src/init.lua'], ['src/info.lua'] = 'return 3\n'}
loader()
F:finish()
assert(#F.moves == 0 and not F.files[F.root .. "/src/init.lua"] and F.starts == 0)
assert(table.concat(F.messages):find("integralnosci", 1, true))
print("PASS first installation rejects same-size corruption before publishing")

F = fixture()
F.manifest = manifest:gsub('"src/info.lua"', '"user/info.lua"')
loader()
F:finish()
assert(#F.downloads == 2 and #F.moves == 0)
print("PASS manifest must describe release-owned paths")

F = fixture()
F.files[F.root .. "/loader.lua"] = "old loader"
F.files[F.root .. "/src/init.lua"] = "old partial init"
F.files[F.root .. "/src/info.lua"] = "old info"
F.files[F.root .. "/src/core/bootstrap.lua"] = "old bootstrap"
F.files[F.root .. "/src/core/updater.lua"] = "old updater"
F.files[F.root .. "/.install/manifest.lua"] = manifest
F.files[F.root .. "/user/info.lua"] = "user data"
F.reject = function(from, to) return from:find("/files/", 1, true) and to == F.root .. "/src/info.lua" end
package_script()
F:finish()
assert(F.starts == 0 and F.files[F.root .. "/src/init.lua"] == "old partial init")
assert(F.files[F.root .. "/loader.lua"] == "old loader" and F.files[F.root .. "/src/info.lua"] == "old info")
assert(not F.files[F.root .. "/VERSION"] and not F.files[F.root .. "/installed_manifest.lua"])
F.reject = nil
local count = #F.downloads
package_script()
assert(F.downloads[count + 1].path ~= F.downloads[1].path)
F:emit("sysDownloadDone", F.downloads[1].path)
assert(#F.downloads == count + 1)
F:finish(count + 1)
assert(F.moves[#F.moves].to == F.root .. "/src/init.lua", "entry point must be promoted last")
assert(F.files[F.root .. "/src/init.lua"] == payload["src/init.lua"] and F.files[F.root .. "/VERSION"] == "0.213\n")
assert(F.files[F.root .. "/installed_manifest.lua"] == manifest and F.files[F.root .. "/user/info.lua"] == "user data")
assert(F:fire(0.1) and F.starts == 1)
print("PASS generated Mudlet package rolls back incomplete publish and retries without touching user data")

F = fixture()
F.reject = function(_, to) return to == F.root .. "/src/init.lua" end
loader()
F:finish()
for _, rel in ipairs({"loader.lua", "src/info.lua", "installed_manifest.lua", "VERSION"}) do
    assert(not F.files[F.root .. "/" .. rel], "published file survived failure: " .. rel)
end
assert(F.starts == 0)
print("PASS failure of the final activation restores unpublished state")

F = fixture()
loader()
assert(F:fire(60) and not next(F.handlers))
loader()
assert(F.downloads[2].path ~= F.downloads[1].path)
F:emit("sysDownloadDone", F.downloads[1].path)
assert(#F.downloads == 2)
F:finish(2)
assert(F:fire(0.1) and F.starts == 1)
print("PASS timeout detaches callbacks and permits retry")

F = fixture()
F.files[F.root .. "/src/init.lua"] = "current runtime"
F.files[F.root .. "/VERSION"] = "0.213\n"
F.start_error = true
package_script()
assert(F.starts == 1 and #F.downloads == 0 and #F.moves == 0)
assert(table.concat(F.messages):find("simulated runtime error", 1, true))
print("PASS existing installation starts locally without reinstalling on a runtime error")

F = fixture()
F.files[F.root .. "/src/init.lua"] = "manual runtime"
F.files[F.root .. "/src/core/bootstrap.lua"] = "manual bootstrap"
F.files[F.root .. "/src/core/updater.lua"] = "manual updater"
package_script()
assert(F.starts == 1 and #F.downloads == 0)
print("PASS manual installations without VERSION still start locally")
