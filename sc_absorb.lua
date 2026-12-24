--[[
    sc_absorb.lua - bosses that absorb an element and are healed by skillchains that carry it.

    Degei (Sortie D) and Aita (Sortie H) take the element of the TP move they used last and absorb it,
    so any skillchain with that element heals them (and strengthens them): BG-Wiki's Degei and Aita
    pages, and FFXIAH's Sortie weapon skill thread (topic 58847), which lists the skillchains to avoid
    for each move. Vivisection leaves them with no element until their next move.

    Other Sortie bosses never want one kind of skillchain, whatever they do: they absorb its damage or
    get stronger from it (Valdimar, 2026-12-23). Dhartok, Skomora and Triboulex: Darkness (Dhartok
    Distortion too, 2026-12-24); Gartell and Leshonn: Light. Umbra and Radiance, the level 4 forms, count too. Those are A.FIXED, found by the
    target's name.

    The moves are read from action packets (category 11: a monster's TP move finishing), by name, so
    this needs no ability ids. A skillchain heals when its sc_info element list holds the element.
]]
local A = {}

-- TP move -> element absorbed (sc_info's names: Lightning is Thunder)
A.MOVES = {
    ['Flaming Kick'] = 'Fire',
    ['Flashflood'] = 'Water',
    ['Icy Grasp'] = 'Ice',
    ['Eroding Flesh'] = 'Earth',
    ['Fulminous Smash'] = 'Lightning',
}
A.RESET = {['Vivisection'] = true}
A.BOSSES = {['Degei'] = true, ['Aita'] = true}
A.FIXED = {
    ['Dhartok'] = {'Darkness', 'Umbra', 'Distortion'},  -- Distortion: Valdimar, 2026-12-24
    ['Skomora'] = {'Darkness', 'Umbra'},
    ['Triboulex'] = {'Darkness', 'Umbra'},
    ['Gartell'] = {'Light', 'Radiance'},
    ['Leshonn'] = {'Light', 'Radiance'},
}
A.WEAK = {Fire = 'Water', Water = 'Lightning', Ice = 'Fire', Earth = 'Wind', Lightning = 'Earth'}  -- the magic that procs him
A.NAME = {Lightning = 'Thunder'}           -- how the window names an element
A.ORDER = {'Liquefaction', 'Induration', 'Reverberation', 'Scission', 'Detonation', 'Impaction',
    'Transfixion', 'Compression', 'Fusion', 'Fragmentation', 'Gravitation', 'Distortion', 'Light', 'Darkness'}

local modes = {}                           -- [mob id] = {boss, move, element, time}

local function contains(t, v)
    for _, x in ipairs(t or {}) do
        if x == v then return true end
    end
    return false
end

-- true when skillchain `prop` is one the boss mustn't get: it carries the element he absorbs, or it's
-- on a fixed boss's list
function A.heals(prop, m)
    if m == nil or prop == nil then return false end
    if m.fixed then return contains(m.fixed, prop) end
    return contains(sc_info[prop], m.element)
end

-- the skillchains to avoid, in a fixed order (an absorbing boss: levels 1-3; a fixed one: its list)
function A.avoid(m)
    if m.fixed then return m.fixed end
    local t = {}
    for _, p in ipairs(A.ORDER) do
        if A.heals(p, m) then t[#t + 1] = p end
    end
    return t
end

function A.element_name(e) return A.NAME[e] or e end

function A.set(id, boss, move)
    local el = A.MOVES[move]
    if el then
        modes[id] = {boss = boss, move = move, element = el, time = os.clock()}
    elseif A.RESET[move] then
        modes[id] = nil
    end
end

function A.get(id)
    return id and modes[id]
end

-- the warning for a target mob ({id, name}): a tracked mode, else a fixed boss's list
function A.for_target(mob)
    if not mob then return nil end
    local m = modes[mob.id]
    if m then return m end
    local list = mob.name and A.FIXED[mob.name]
    if list then return {boss = mob.name, fixed = list} end
    return nil
end

function A.clear(id)
    if id then modes[id] = nil else modes = {} end
end

-- raw 'action' event
function A.action(act)
    if act.category ~= 11 then return end
    local mob = windower.ffxi.get_mob_by_id(act.actor_id)
    if not mob or not A.BOSSES[mob.name] then return end
    local ab = res.monster_abilities[act.param]
    local name = ab and (ab.english or ab.en)
    if name then A.set(act.actor_id, mob.name, name) end
end

return A
