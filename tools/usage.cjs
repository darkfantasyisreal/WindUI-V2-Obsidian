// Ship the same example modules that run in the Studio showcase.
const fs = require("node:fs");
function moduleBody(name) {
  return fs.readFileSync("examples/" + name + ".luau", "utf8").trimEnd();
}
fs.mkdirSync("dist", { recursive: true });
fs.writeFileSync("dist/WindUI Usage.luau", [
  `-- For a private repo pass { GitHubToken = readOnlyToken } to this chunk.
local function loadWindUI(options)
    local repo = "darkfantasyisreal/WindUI-V2-Obsidian"
    local token = type(options) == "table" and options.GitHubToken
    local authorized = type(token) == "string" and token ~= ""
    local chunk
    if not authorized then
        local ok, source = pcall(function()
            return game:HttpGet("https://raw.githubusercontent.com/" .. repo .. "/main/dist/main.luau")
        end)
        if ok and type(source) == "string" and source:find("%S") then
            chunk = loadstring(source, "@WindUI")
        end
    end
    if not chunk then
        assert(syn and type(syn.request) == "function", "WindUI requires syn.request for private GitHub access")
        local headers = { Accept = "application/vnd.github.raw+json" }
        if authorized then
            headers.Authorization = "Bearer " .. token
        end
        local ok, res = pcall(syn.request, {
            Url = "https://api.github.com/repos/" .. repo .. "/contents/dist/main.luau?ref=main",
            Method = "GET",
            Headers = headers,
        })
        assert(ok and type(res) == "table", "WindUI could not reach GitHub")
        if res.StatusCode ~= 200 then
            error("WindUI GitHub HTTP " .. tostring(res.StatusCode) .. ". Check repository access and GitHubToken.")
        end
        assert(type(res.Body) == "string" and res.Body:find("%S"), "WindUI received an empty response")
        chunk = loadstring(res.Body, "@WindUI")
    end
    assert(chunk, "GitHub did not return valid WindUI source")
    return chunk()
end

local WindUI = loadWindUI(...)`,
  '-- Generated from examples/Showcase and examples/V2Sliders by tools/usage.cjs.',
  'local function showcaseModule()', moduleBody("Showcase"), 'end',
  'local function slidersModule()', moduleBody("V2Sliders"), 'end',
  'local w, home, _, background, sample = showcaseModule()(WindUI)',
  'slidersModule()(w)',
  'return w, home, background, sample, WindUI', ''
].join("\n"));
