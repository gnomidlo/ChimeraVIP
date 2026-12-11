-- ChimeraVIP persistent loader. Paste once as a Mudlet Script.
chimera_vip = chimera_vip or {}
local C = chimera_vip
local repository = "gnomidlo/ChimeraVIP"
local raw = "https://raw.githubusercontent.com/" .. repository .. "/"
local root = getMudletHomeDir():gsub("\\", "/") .. "/ChimeraVIP"
local entry = "src/init.lua"
C.root_dir = root
C.raw_base = raw .. "main/"

local function report(message, color)
    cecho("\n<" .. color .. ">[ChimeraVIP]<reset> " .. tostring(message) .. "\n")
end

local function read(path)
    local file, err = io.open(path, "rb")
    if not file then return nil, err end
    local contents, why = file:read("*a")
    file:close()
    return contents, why
end

local function write(path, data)
    local file, err = io.open(path, "wb")
    if not file then return nil, err end
    local written, why = file:write(data)
    local closed, close_error = file:close()
    return written and closed, why or close_error
end

local function exists(path)
    local file = io.open(path, "rb")
    if not file then return false end
    file:close()
    return true
end

local function local_version()
    local version = read(root .. "/VERSION")
    return version and version:match("^%s*([^%s]+)")
end

local function start_local()
    local version = local_version()
    if version then C.version = version end
    local ok, err = pcall(dofile, root .. "/" .. entry)
    if not ok then report("Blad startu: " .. tostring(err), "orange") end
end

if C.cancel_first_install then C.cancel_first_install() end
-- The old online installer left this manifest even when a file move failed.
-- Without it, allow legacy manual copies that never shipped a VERSION file.
local legacy_install = not exists(root .. "/.install/manifest.lua")
    and exists(root .. "/src/core/bootstrap.lua") and exists(root .. "/src/core/updater.lua")
if exists(root .. "/" .. entry) and (local_version() or legacy_install) then
    start_local()
    return
end

-- BEGIN GENERATED GIT BLOB HASH
local hash = (function()
-- Git blob SHA-1 for download integrity (not an authentication mechanism).
-- Arithmetic fallback keeps the release tests compatible with plain Lua 5.1.
local H = {}
local MOD = 4294967296
local function bxor(a,b)
    local result, weight = 0,1
    for _=1,32 do
        local x,y=a%2,b%2
        if x~=y then result=result+weight end
        a=math.floor(a/2); b=math.floor(b/2); weight=weight*2
    end
    return result
end
local function band(a,b) return (a+b-bxor(a,b))/2 end
local ok, bits = pcall(require,"bit")
if ok then
    bxor=function(a,b) return bits.bxor(a,b)%MOD end
    band=function(a,b) return bits.band(a,b)%MOD end
end
local function rol(a,n)
    local divisor=2^(32-n)
    return (a%divisor)*2^n+math.floor(a/divisor)
end
local function word(n)
    return string.char(math.floor(n/16777216)%256,math.floor(n/65536)%256,math.floor(n/256)%256,n%256)
end
function H.sha1(data)
    local size=#data
    data=data..string.char(128)..string.rep("\0",(55-size)%64)
        ..word(math.floor(size/536870912))..word((size*8)%MOD)
    local h0,h1,h2,h3,h4=1732584193,4023233417,2562383102,271733878,3285377520
    for offset=1,#data,64 do
        local w={}
        for i=0,15 do
            local a,b,c,d=data:byte(offset+i*4,offset+i*4+3)
            w[i]=a*16777216+b*65536+c*256+d
        end
        for i=16,79 do w[i]=rol(bxor(bxor(w[i-3],w[i-8]),bxor(w[i-14],w[i-16])),1) end
        local a,b,c,d,e=h0,h1,h2,h3,h4
        for i=0,79 do
            local f,k
            if i<20 then f=band(b,c)+band(MOD-1-b,d); k=1518500249
            elseif i<40 then f=bxor(bxor(b,c),d); k=1859775393
            elseif i<60 then f=bxor(bxor(band(b,c),band(b,d)),band(c,d)); k=2400959708
            else f=bxor(bxor(b,c),d); k=3395469782 end
            local next_a=(rol(a,5)+f+e+k+w[i])%MOD
            e=d; d=c; c=rol(b,30); b=a; a=next_a
        end
        h0=(h0+a)%MOD; h1=(h1+b)%MOD; h2=(h2+c)%MOD; h3=(h3+d)%MOD; h4=(h4+e)%MOD
    end
    return string.format("%08x%08x%08x%08x%08x",h0,h1,h2,h3,h4)
end
function H.blob(data) return H.sha1("blob "..#data.."\0"..data) end
return H
end)()
-- END GENERATED GIT BLOB HASH

local ok_lfs, lfs = pcall(require, "lfs")
if not ok_lfs then report("Nie mozna utworzyc katalogu instalacji: brak LuaFileSystem.", "orange"); return end

local function parent(path)
    local dir = path:match("^(.*)/[^/]+$")
    if not dir then return path end
    if dir == "" or dir:match("^%a:$") then return dir .. "/" end
    return dir
end

local function mkdirs(path)
    if lfs.attributes(path, "mode") == "directory" then return true end
    local dir = parent(path)
    if dir == path then return nil, path end
    local ok, err = mkdirs(dir)
    if not ok then return nil, err end
    local created, why = lfs.mkdir(path)
    if created or lfs.attributes(path, "mode") == "directory" then return true end
    return nil, why
end

local function is_hex(value)
    return type(value) == "string" and #value == 40 and value:match("^%x+$")
end

local function release_path(path)
    if path == "loader.lua" then return true end
    if type(path) ~= "string" or not (path:match("^src/") or path:match("^plugins/")) or
        path:find("//", 1, true) or path:sub(-1) == "/" then return false end
    for part in path:gmatch("[^/]+") do
        if not part:match("^[%w_][%w_.-]*$") or part:sub(-1) == "." then return false end
    end
    return true
end

local function load_text(data, name)
    if type(data) ~= "string" or data:byte(1) == 27 then return nil, "brak tekstu Lua" end
    return loadstring(data, "@" .. name)
end

local function parse_manifest(data)
    local chunk = load_text(data, "manifest.lua")
    if not chunk then return nil end
    setfenv(chunk, {})
    local ok, manifest = pcall(chunk)
    if not ok or type(manifest) ~= "table" or manifest.name ~= "ChimeraVIP" or manifest.schema ~= 2 or
        type(manifest.version) ~= "string" or not manifest.version:match("^%d[%w.%-]+$") or
        type(manifest.files) ~= "table" or type(manifest.file_meta) ~= "table" then return nil end
    local seen = {}
    local files, entries = manifest.files, 0
    for index, path in pairs(files) do
        if type(index) ~= "number" or index % 1 ~= 0 or index < 1 or index > #files or
            not release_path(path) or seen[path:lower()] then return nil end
        local meta = manifest.file_meta[path]
        if type(meta) ~= "table" or not is_hex(meta.hash) or type(meta.size) ~= "number" or
            meta.size < 0 or meta.size % 1 ~= 0 then return nil end
        seen[path:lower()] = path
        entries = entries + 1
    end
    if entries ~= #files or seen[entry] ~= entry or seen["loader.lua"] ~= "loader.lua" then return nil end
    return manifest
end

-- Every attempt owns its filenames. A late download after reset or timeout
-- cannot be mistaken for a callback from the new attempt.
local staging = root .. "/.install"
local made_staging, staging_error = mkdirs(staging)
if not made_staging then report("Nie mozna utworzyc katalogu instalacji: " .. tostring(staging_error), "orange"); return end
local request
repeat
    C.first_install_attempt = (C.first_install_attempt or 0) + 1
    request = staging .. "/request-" .. os.time() .. "-" .. C.first_install_attempt
until not lfs.attributes(request)
local made_request, request_error = lfs.mkdir(request)
if not made_request then report("Nie mozna utworzyc katalogu instalacji: " .. tostring(request_error), "orange"); return end

local done_id, error_id, timer
local waiting = {}
local active = true
local snapshot, manifest, manifest_data, remaining

local function cleanup()
    active = false
    if done_id then killAnonymousEventHandler(done_id) end
    if error_id then killAnonymousEventHandler(error_id) end
    if timer then killTimer(timer) end
    if C.cancel_first_install == cleanup then C.cancel_first_install = nil end
end

local function fail(message)
    cleanup()
    report(message .. " Mozesz ponowic instalacje przez przeladowanie profilu.", "orange")
end

local function arm_timeout()
    if timer then killTimer(timer) end
    timer = tempTimer(60, function()
        timer = nil
        fail("Przekroczono czas pierwszej instalacji.")
    end)
end

local function fetch(path, url, callback)
    waiting[path] = callback
    local ok, result, why = pcall(downloadFile, path, url)
    if active and (not ok or result == false) then
        fail("Nie mozna uruchomic pobierania: " .. tostring(why or result))
    end
end

local function publish()
    if local_version() and exists(root .. "/" .. entry) then
        cleanup()
        start_local()
        return
    end
    local stage = request .. "/files"
    local ok, err = write(stage .. "/VERSION", manifest.version .. "\n")
    if ok then ok, err = write(stage .. "/installed_manifest.lua", manifest_data) end
    if not ok then fail("Blad przygotowania metadanych: " .. tostring(err)); return end

    local backup = request .. "/backup"
    local plan = {}
    -- Save the entry point first if recovering an old partial install. Move
    -- the new one into place last, once all dependencies and metadata exist.
    plan[1] = {rel = entry}
    for _, rel in ipairs(manifest.files) do
        if rel ~= entry then plan[#plan + 1] = {rel = rel} end
    end
    plan[#plan + 1] = {rel = "installed_manifest.lua"}
    plan[#plan + 1] = {rel = "VERSION"}

    for _, item in ipairs(plan) do
        item.target = root .. "/" .. item.rel
        item.previous = backup .. "/" .. item.rel
        item.source = stage .. "/" .. item.rel
        local made, why = mkdirs(parent(item.target))
        local mode = lfs.attributes(item.target, "mode")
        if mode and mode ~= "file" then
            fail("Nie mozna podmienic " .. item.rel .. ": sciezka nie jest plikiem.")
            return
        end
        if made and mode then
            made, why = mkdirs(parent(item.previous))
        end
        if not made then fail("Blad przygotowania " .. item.rel .. ": " .. tostring(why)); return end
    end

    local function rollback(message)
        local restored = true
        -- If the entry was moved out, leave it absent until all earlier files
        -- have been restored. Startup can then resume installation on failure.
        for index = #plan, 1, -1 do
            local item = plan[index]
            if item.published and not os.remove(item.target) then restored = false end
            if item.backed_up then
                if index ~= 1 or restored then
                    if not os.rename(item.previous, item.target) then restored = false end
                end
            end
        end
        if not restored then
            message = message .. " Czesciowa kopia pozostala w " .. backup .. "."
        end
        fail(message)
    end

    for _, item in ipairs(plan) do
        if lfs.attributes(item.target) then
            local moved, why = os.rename(item.target, item.previous)
            if not moved then rollback("Nie mozna zabezpieczyc " .. item.rel .. ": " .. tostring(why)); return end
            item.backed_up = true
        end
    end

    for index = 2, #plan do
        local item = plan[index]
        local moved, why = os.rename(item.source, item.target)
        if not moved then rollback("Nie mozna zapisac " .. item.rel .. ": " .. tostring(why)); return end
        item.published = true
    end
    local moved, why = os.rename(plan[1].source, plan[1].target)
    if not moved then rollback("Nie mozna wlaczyc instalacji: " .. tostring(why)); return end
    cleanup()
    report("Zainstalowano wersje " .. manifest.version .. ".", "aquamarine")
    tempTimer(0.1, start_local)
end

local function receive_manifest(path)
    manifest_data = read(path)
    manifest = parse_manifest(manifest_data)
    if not manifest then fail("Nieprawidlowy manifest wydania."); return end
    local targets = {}
    for _, rel in ipairs(manifest.files) do
        local target = request .. "/files/" .. rel
        local made, why = mkdirs(parent(target))
        if not made then fail("Nie mozna przygotowac " .. rel .. ": " .. tostring(why)); return end
        targets[#targets + 1] = {target = target, rel = rel}
    end
    remaining = #targets
    for _, target in ipairs(targets) do
        if not active then break end
        local rel = target.rel
        fetch(target.target, snapshot .. rel, function(path)
            local data = read(path)
            local meta = manifest.file_meta[rel]
            if not data or #data ~= meta.size or hash.blob(data) ~= meta.hash:lower() then
                fail("Blad integralnosci pliku " .. rel .. ".")
                return
            end
            if rel:match("%.lua$") and not load_text(data, rel) then
                fail("Blad skladni pliku " .. rel .. ".")
                return
            end
            remaining = remaining - 1
            if remaining == 0 then publish() end
        end)
    end
end

done_id = registerAnonymousEventHandler("sysDownloadDone", function(_, filename)
    local callback = waiting[filename]
    if not active or not callback then return end
    waiting[filename] = nil
    arm_timeout()
    callback(filename)
end)
error_id = registerAnonymousEventHandler("sysDownloadError", function(_, err, filename)
    if active and waiting[filename] then fail("Blad pobierania: " .. tostring(err)) end
end)
C.cancel_first_install = cleanup
arm_timeout()
report("Pierwsza instalacja - pobieram wydanie z GitHuba...", "aquamarine")
fetch(request .. "/commit.json", "https://api.github.com/repos/" .. repository .. "/commits/main", function(path)
    local data = read(path)
    local ok, value = pcall(function() return yajl.to_value(data) end)
    local sha = ok and type(value) == "table" and value.sha
    if not is_hex(sha) then fail("Nie mozna ustalic commita wydania."); return end
    snapshot = raw .. sha .. "/"
    fetch(request .. "/manifest.lua", snapshot .. "manifest.lua", receive_manifest)
end)
