--[[
    sc_absorb.lua - bosses that absorb an element and are healed by skillchains that carry it.

    Degei (Sortie D) and Aita (Sortie H) take the element of the TP move they used last and absorb it,
    so any skillchain with that element heals them (and strengthens them): BG-Wiki's Degei and Aita
    pages, and FFXIAH's Sortie weapon skill thread (topic 58847), which lists the skillchains to avoid
    for each move. Vivisection leaves them with no element until their next move.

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

-- true when skillchain `prop` carries the element the mode absorbs
function A.heals(prop, m)
    return m ~= nil and prop ~= nil and contains(sc_info[prop], m.element)
end

-- the skillchains (levels 1-3) that would heal, in a fixed order
function A.avoid(m)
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
