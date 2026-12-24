--[[
    sc_nui.lua - SkillchainsRedux drawn as one of the game's own windows, with nui
    (github.com/jintawk/nui, vendored in plugin/nui, compiled into libs/_skillchainsredux.dll).

    SkillchainsRedux.lua builds a model of what to show (see draw()) and hands it here. While nui is
    running this draws it; otherwise active() is false and SkillchainsRedux.lua uses its text box.

    The layer is built at 0,0 and placed with layer_pos(), so dragging the window never re-parses it.
    Text in the game font is ASCII only: anything else would show as '?', so it is stripped here.
]]
local V = {}

local fmt, concat, floor, max = string.format, table.concat, math.floor, math.max

local LAYER = 1
local PAD_X, TOP, LINE, BOTTOM = 14, 16, 17, 10
local MIN_W = 210

-- Element colours for the game font. The game draws text additively, so the text box's darker
-- colours (Dark 0,0,204, Earth 153,76,0, Gravitation 102,51,0) are lifted to stay readable.
local EL = {
    Light = 'FFFFFFFF', Dark = '8C8CFFFF', Ice = '00FFFFFF', Water = '3C78FFFF',
    Earth = 'D29646FF', Wind = '66FF66FF', Fire = 'FF4040FF', Lightning = 'FF55FFFF',
    Gravitation = 'B48C5AFF', Fragmentation = 'FA9CF7FF', Fusion = 'FF7878FF', Distortion = '50AAFFFF',
}
EL.Darkness, EL.Umbra, EL.Compression = EL.Dark, EL.Dark, EL.Dark
EL.Radiance, EL.Transfixion = EL.Light, EL.Light
EL.Induration, EL.Reverberation, EL.Scission = EL.Ice, EL.Water, EL.Earth
EL.Detonation, EL.Liquefaction, EL.Impaction = EL.Wind, EL.Fire, EL.Lightning
V.colours = EL

local WHITE, GREY, DIM = 'FFFFFFFF', 'A8B0BCFF', '7C8490FF'
local RED, RED_DIM = 'FF5A5AFF', 'C08080FF'
local TIMER = {
    wait  = {label = 'Wait',  text = 'FF5050FF', gauge = 'E05040FF'},
    go    = {label = 'Go!',   text = '50FF50FF', gauge = '7CD97CFF'},
    burst = {label = 'Burst', text = '9AB4FFFF', gauge = '7C9CFFFF'},
}

local nui, S             -- the DLL's module table; the settings table
local state = 'off'      -- off | waiting | running | failed
local why                -- the reason when failed / missing
local next_try, waited_since, said_wait = 0, nil, false
local widths             -- metrics().moji
local f, uiscale = 1, 1
local style, next_style = nil, 0
local shown, last_text, w, h = false, nil, 0, 0
local drag                -- {dx, dy} while dragging

local function now() return os.clock() end
local function chat(s) windower.add_to_chat(207, '[SkillchainsRedux] ' .. s) end
local function px(n) return fmt('%d', n >= 0 and floor(n + 0.5) or -floor(-n + 0.5)) end
local function ascii(s) return (tostring(s or ''):gsub('[\r\n\t]', ' '):gsub('[\128-\255]+', '?')) end

local function tw(s)
    if not widths then return #s * 7 end
    local n = 0
    for i = 1, #s do
        n = n + (widths[s:byte(i) - 31] or 7)
    end
    return n
end
V.width = tw

local function pos()
    return S.nui.x, S.nui.y
end

function V.scale_factor()
    local ws = windower.get_windower_settings()
    local x_res, ui_x = ws.x_res or ws.ui_x_res or 1920, ws.ui_x_res or ws.x_res or 1920
    uiscale = x_res / ui_x
    local sc = S.nui.scale
    local v
    if sc == 'one' then v = 1
    elseif sc == 'ui' or sc == nil then v = uiscale
    else v = tonumber(sc) or uiscale end
    if v < 0.25 then v = 0.25 elseif v > 4 then v = 4 end
    return v, ws
end

local function apply_screen()
    local ws
    f, ws = V.scale_factor()
    nui.screen(ws.x_res or ws.ui_x_res, ws.y_res or ws.ui_y_res, true, f)
end

-- Loads the DLL. Returns false (and why) when it isn't there; the text box is used then.
function V.init(settings)
    S = settings
    if S.ui == 'text' then
        why = 'ui is set to text (//sc ui nui to switch)'
        return false
    end
    local path = windower.addon_path:gsub('\\', '/') .. 'libs/?.dll;'
    if not package.cpath:find(path, 1, true) then
        package.cpath = path .. package.cpath
    end
    local ok, mod = pcall(require, '_skillchainsredux')
    if not ok or type(mod) ~= 'table' then
        why = 'libs/_skillchainsredux.dll is missing or could not load'
        chat('the DLL is missing (libs/_skillchainsredux.dll): using the text box. See the README to build it.')
        state = 'failed'
        return false
    end
    nui = mod
    state = 'waiting'
    waited_since = now()
    return true
end

function V.active() return state == 'running' end
function V.loaded() return nui ~= nil end

-- Called from prerender: starts nui (retrying while the game's renderer isn't up yet) and follows the
-- window style chosen in the game's config menu.
function V.tick()
    if state == 'waiting' then
        local t = now()
        if t < next_try then return end
        local ok, msg, retry = nui.start()
        if ok then
            state = 'running'
            local m = nui.metrics()
            widths = m and m.moji
            apply_screen()
            next_style = 0
            if said_wait then chat('drawing with nui now.') end
        elseif retry then
            next_try = t + max(1, (tonumber(retry) or 1000) / 1000)
            if not said_wait and t - waited_since > 20 then
                said_wait = true
                chat('nui is waiting for the game (' .. ascii(msg) .. '); the text box shows meanwhile.')
            end
        else
            state = 'failed'
            why = ascii(msg)
            chat('nui could not hook the game: ' .. why .. '. Using the text box; //sc ui shows the status.')
        end
        return
    end
    if state == 'running' and now() >= next_style then
        next_style = now() + 2
        local ok, ty = pcall(nui.wtread)
        if ok and ty and ty ~= style then
            style = ty
            nui.wintype(ty)
        end
    end
end

function V.rescreen()
    if state == 'running' then
        apply_screen()
        last_text = nil
    end
end

local function place()
    local x, y = pos()
    nui.layer_pos(LAYER, floor(x + 0.5), floor(y + 0.5))
end

--[[ model:
    {timer = {kind = 'wait'|'go'|'burst', secs = n, frac = 0..1} or nil,
     step = n or nil, name = 'Savage Blade' or nil,
     props = {'Fusion', ...} or nil, bound = n or nil, elements = {'Fire', 'Light'} or nil,
     rows = {{name = ..., lv = n, prop = ...}, ...},
     colour = bool, note = {'line', ...} (the move placeholder),
     absorb = {boss, element, element_name, move, weak, avoid = {'Liquefaction', ...}} or nil
              (rows then carry heals = true for a skillchain that would heal him)}
]]
function V.draw(m)
    local cmds, n = {}, 0
    local function add(...) n = n + 1; cmds[n] = concat({...}, '\t') end
    local function text(x, y, colour, s) add('T', px(x), px(y), colour, s) end
    local col = m.colour
    local function pc(p) return col and EL[p] or WHITE end

    local lines, y = {}, TOP
    local need = 0

    if m.absorb then
        local a = m.absorb
        local parts, x = {}, 0
        local function part(s, c) parts[#parts + 1] = {x = x, s = s, c = c}; x = x + tw(s) end
        if a.fixed then
            part(ascii(a.boss) .. ' absorbs ', RED)
            part(a.avoid[1], col and EL[a.avoid[1]] or RED)
            part(' or gets stronger from it', DIM)
            lines[#lines + 1] = {y = y, parts = parts}
            need = max(need, x)
            y = y + LINE
            parts, x = {}, 0
            part("Don't make: ", RED)
        else
            part(ascii(a.boss) .. ' absorbs ', RED)
            part(a.element_name, col and EL[a.element] or RED)
            part('  (' .. ascii(a.move) .. ', weak to ' .. a.weak .. ')', DIM)
            lines[#lines + 1] = {y = y, parts = parts}
            need = max(need, x)
            y = y + LINE
            parts, x = {}, 0
            part("Don't make: ", RED)
        end
        for i, p in ipairs(a.avoid) do
            if i > 1 then part(', ', GREY) end
            part(p, col and EL[p] or WHITE)
        end
        lines[#lines + 1] = {y = y, parts = parts}
        need = max(need, x)
        y = y + LINE
        if m.timer or m.step or (m.rows and #m.rows > 0) then
            lines[#lines + 1] = {y = y + 3, rule = true}
            y = y + 9
        end
    end

    if m.timer then
        local t = TIMER[m.timer.kind] or TIMER.go
        local secs = m.timer.kind == 'burst' and fmt('%d', m.timer.secs) or fmt('%.1f', m.timer.secs)
        lines[#lines + 1] = {y = y, timer = t, secs = secs, frac = m.timer.frac}
        need = max(need, tw(t.label) + 40 + tw(secs))
        y = y + LINE + 9
    end
    if m.step and m.name then
        local a, b = 'Step ' .. m.step, ascii(m.name)
        lines[#lines + 1] = {y = y, step = a, name = b}
        need = max(need, tw(a) + 10 + tw(b))
        y = y + LINE
    end
    if m.bound or (m.props and #m.props > 0) or (m.elements and #m.elements > 0) then
        local parts, x = {}, 0
        local function part(s, c) parts[#parts + 1] = {x = x, s = s, c = c}; x = x + tw(s) end
        if m.bound then
            part('Chainbound Lv.' .. m.bound, WHITE)
        elseif m.props and #m.props > 0 then
            for i, p in ipairs(m.props) do
                if i > 1 then part(', ', GREY) end
                part(p, pc(p))
            end
        end
        if m.elements and #m.elements > 0 then
            if x > 0 then x = x + 10 end
            part('(', GREY)
            for i, e in ipairs(m.elements) do
                if i > 1 then part(', ', GREY) end
                part(e, pc(e))
            end
            part(')', GREY)
        end
        lines[#lines + 1] = {y = y, parts = parts}
        need = max(need, x)
        y = y + LINE
    end
    if m.note then
        for _, s in ipairs(m.note) do
            s = ascii(s)
            lines[#lines + 1] = {y = y, note = s}
            need = max(need, tw(s))
            y = y + LINE
        end
    end

    local rows = m.rows or {}
    local c_lv, c_prop, c_heal, tag = 0, 0, 0, 'HEALS'
    if #rows > 0 then
        if #lines > 0 and not lines[#lines].rule then
            lines[#lines + 1] = {y = y + 3, rule = true}
            y = y + 9
        end
        local nw, lw, pw, any_heal = 0, 0, 0, false
        for _, r in ipairs(rows) do
            r.name = ascii(r.name)
            r.lvs = 'Lv.' .. r.lv
            nw = max(nw, tw(r.name)); lw = max(lw, tw(r.lvs)); pw = max(pw, tw(r.prop))
            any_heal = any_heal or r.heals
        end
        c_lv = nw + 14
        c_prop = c_lv + lw + 10
        c_heal = c_prop + pw + 10
        tag = m.absorb and m.absorb.fixed and 'AVOID' or 'HEALS'
        need = max(need, any_heal and c_heal + tw(tag) or c_prop + pw)
        for _, r in ipairs(rows) do
            lines[#lines + 1] = {y = y, row = r}
            y = y + LINE
        end
    end

    w = max(MIN_W, need + PAD_X * 2)
    w = floor((w + 7) / 8) * 8            -- fewer width changes from one target to the next
    h = y + BOTTOM

    add('W', '0', '0', px(w), px(h), 'SkillchainsRedux')
    local right = w - PAD_X
    for _, l in ipairs(lines) do
        if l.timer then
            text(PAD_X, l.y, l.timer.text, l.timer.label)
            text(right - tw(l.secs), l.y, WHITE, l.secs)
            local fr = l.frac or 0
            if fr < 0 then fr = 0 elseif fr > 1 then fr = 1 end
            add('G', px(PAD_X), px(l.y + LINE), px(w - PAD_X * 2), '7', fmt('%.4f', fr), l.timer.gauge)
        elseif l.step then
            text(PAD_X, l.y, GREY, l.step)
            text(PAD_X + tw(l.step) + 10, l.y, WHITE, l.name)
        elseif l.parts then
            for _, p in ipairs(l.parts) do text(PAD_X + p.x, l.y, p.c, p.s) end
        elseif l.note then
            if l.note ~= '' then text(PAD_X, l.y, GREY, l.note) end
        elseif l.rule then
            add('R', px(PAD_X - 4), px(l.y), px(right + 4), px(l.y + 1), 'FFFFFF30')
        elseif l.row then
            local r = l.row
            if r.heals then
                text(PAD_X, l.y, RED_DIM, r.name)
                text(PAD_X + c_lv, l.y, RED_DIM, r.lvs)
                text(PAD_X + c_prop, l.y, RED_DIM, r.prop)
                text(PAD_X + c_heal, l.y, RED, tag)
            else
                text(PAD_X, l.y, WHITE, r.name)
                text(PAD_X + c_lv, l.y, r.lv >= 3 and 'FFD98AFF' or GREY, r.lvs)
                text(PAD_X + c_prop, l.y, pc(r.prop), r.prop)
            end
        end
    end

    local s = concat(cmds, '\n')
    if s ~= last_text or not shown then
        local ok, err = nui.layer(LAYER, 0, s)
        if not ok and err then
            chat('nui refused the layer: ' .. ascii(err))
        end
        last_text = s
        place()
    end
    shown = true
end

function V.hide()
    if shown and nui then
        nui.layer(LAYER)
    end
    shown, last_text, drag = false, nil, nil
end

function V.shown() return shown end

-- for Nexus: the nui module while it's drawing, and the window's box (Lua units, f) while shown
function V.module() return state == 'running' and nui or nil end
function V.box()
    if state ~= 'running' or not shown then return nil end
    local x, y = pos()
    return x, y, w, h, f
end

-- Windower mouse event: drag the window anywhere on it (unless locked); clicks on it don't reach the game.
function V.mouse(kind, mx, my)
    if state ~= 'running' or not shown then
        drag = nil
        return false
    end
    local lx, ly
    if S.nui.mouse == 'window' then
        lx, ly = mx / f, my / f
    else
        lx, ly = mx * uiscale / f, my * uiscale / f
    end
    local x, y = pos()
    local inside = lx >= x and lx <= x + w and ly >= y and ly <= y + h
    if kind == 0 then
        if drag then
            S.nui.x, S.nui.y = floor(lx - drag[1] + 0.5), floor(ly - drag[2] + 0.5)
            place()
            return true
        end
        return false
    elseif kind == 1 then
        if inside then
            if not S.nui.lock then drag = {lx - x, ly - y} end
            return true
        end
    elseif kind == 2 then
        if drag then
            drag = nil
            config.save(S)
            return true
        end
        return inside
    elseif inside and (kind == 3 or kind == 4 or kind == 5 or kind == 6) then
        return true
    end
    return false
end

function V.place() if shown then place() end end

function V.describe()
    if state == 'running' then
        local ok, st = pcall(nui.status)
        local d = ok and type(st) == 'table' and (st.describe or st.message) or '?'
        return 'nui window (scale ' .. fmt('%.2f', f) .. '): ' .. ascii(d)
    elseif state == 'waiting' then
        return 'text box while nui waits for the game'
    end
    return 'text box: ' .. (why or 'nui is off')
end

function V.stop()
    if nui then
        pcall(nui.stop)
    end
    state, shown = 'off', false
end

return V
