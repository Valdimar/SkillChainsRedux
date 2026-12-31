--[[
Copyright © 2017, Ivaar
All rights reserved.

Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions are met:

* Redistributions of source code must retain the above copyright
  notice, this list of conditions and the following disclaimer.
* Redistributions in binary form must reproduce the above copyright
  notice, this list of conditions and the following disclaimer in the
  documentation and/or other materials provided with the distribution.
* Neither the name of SkillChains nor the
  names of its contributors may be used to endorse or promote products
  derived from this software without specific prior written permission.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
DISCLAIMED. IN NO EVENT SHALL IVAAR BE LIABLE FOR ANY
DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
(INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND
ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
(INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
]]
_addon.author = 'Valdimar @ Phoenix'
_addon.commands = {'sc', 'skillchainsredux'}  -- Nexus talks to an addon by its folder name
_addon.name = 'SkillchainsRedux'
_addon.version = '3.12'

require('luau')
require('pack')
require('actions')
texts = require('texts')
-- Says in chat when a newer version is on GitHub (once per load; see update_check.lua)
require('update_check').start({
    name    = 'SkillchainsRedux',
    version = _addon.version,
    url     = 'https://raw.githubusercontent.com/Valdimar/SkillChainsRedux/main/SkillchainsRedux.lua',
    page    = 'github.com/Valdimar/SkillChainsRedux',
})

skills = require('skills')
view = require('sc_nui')
absorb = require('sc_absorb')
nexus = require('nexus_client')

_static = S{'WAR','MNK','WHM','BLM','RDM','THF','PLD','DRK','BST','BRD','RNG','SAM','NIN','DRG','SMN','BLU','COR','PUP','DNC','SCH','GEO','RUN'}

default = {}
default.Show = {burst=_static, pet=S{'BST','SMN'}, props=_static, spell=S{'SCH','BLU'}, step=_static, timer=_static, weapon=_static}
default.UpdateFrequency = 0.2
default.aeonic = false
default.color = false
default.display = {text={size=12,font='Consolas'},pos={x=750,y=0},bg={visible=true}}
default.ui = 'nui'                  -- nui: one of the game's own windows; text: the text box
default.hide_in_cutscene = true
default.party_only = true          -- show only chains made by you, your party (trusts too) and their pets
default.shown = true               -- //sc show / hide, saved per character
default.absorb = true              -- warn which skillchains Sortie bosses mustn't get (Degei, Aita, Dhartok...)
default.nui = {x=-1, y=-1, scale='ui', mouse='ui', lock=false}

-- Called Skillchains up to 3.2: the first load copies that folder's settings if there are none here yet.
do
    local here = windower.addon_path .. 'data/settings.xml'
    local old = windower.addon_path .. '../Skillchains/data/settings.xml'
    if not windower.file_exists(here) and windower.file_exists(old) then
        local src = io.open(old, 'rb')
        if src then
            local body = src:read('*a')
            src:close()
            windower.create_dir(windower.addon_path .. 'data')
            local dst = io.open(here, 'wb')
            if dst then
                dst:write(body)
                dst:close()
                windower.add_to_chat(207, '[SkillchainsRedux] copied your settings from addons/Skillchains/data/settings.xml.')
            end
        end
    end
end

settings = config.load(default)
hidden = not settings.shown
if settings.nui.x < 0 or settings.nui.y < 0 then  -- first run: start where the text box was
    settings.nui.x, settings.nui.y = settings.display.pos.x, settings.display.pos.y
end
skill_props = texts.new('',settings.display,settings)
absorb_box = texts.new('', settings.display)  -- the text box's warning while no chain is up (Sortie bosses)
message_ids = S{110,185,187,317,802}
skillchain_ids = S{288,289,290,291,292,293,294,295,296,297,298,299,300,301,385,386,387,388,389,390,391,392,393,394,395,396,397,767,768,769,770}
buff_dur = {[163]=40,[164]=30,[470]=60}
info = {}
resonating = {}
buffs = {}

colors = {}            -- Color codes by Sammeh
colors.Light =         '\\cs(255,255,255)'
colors.Dark =          '\\cs(0,0,204)'
colors.Ice =           '\\cs(0,255,255)'
colors.Water =         '\\cs(0,0,255)'
colors.Earth =         '\\cs(153,76,0)'
colors.Wind =          '\\cs(102,255,102)'
colors.Fire =          '\\cs(255,0,0)'
colors.Lightning =     '\\cs(255,0,255)'
colors.Gravitation =   '\\cs(102,51,0)'
colors.Fragmentation = '\\cs(250,156,247)'
colors.Fusion =        '\\cs(255,102,102)'
colors.Distortion =    '\\cs(51,153,255)'
colors.Darkness =      colors.Dark
colors.Umbra =         colors.Dark
colors.Compression =   colors.Dark
colors.Radiance =      colors.Light
colors.Transfixion =   colors.Light
colors.Induration =    colors.Ice
colors.Reverberation = colors.Water
colors.Scission =      colors.Earth
colors.Detonation =    colors.Wind
colors.Liquefaction =  colors.Fire
colors.Impaction =     colors.Lightning

skillchains = {'Light','Darkness','Gravitation','Fragmentation','Distortion','Fusion','Compression','Liquefaction','Induration','Reverberation','Transfixion','Scission','Detonation','Impaction','Radiance','Umbra'}

sc_info = {
    Radiance = {'Fire','Wind','Lightning','Light', lvl=4},
    Umbra = {'Earth','Ice','Water','Dark', lvl=4},
    Light = {'Fire','Wind','Lightning','Light', Light={4,'Light','Radiance'}, lvl=3},
    Darkness = {'Earth','Ice','Water','Dark', Darkness={4,'Darkness','Umbra'}, lvl=3},
    Gravitation = {'Earth','Dark', Distortion={3,'Darkness'}, Fragmentation={2,'Fragmentation'}, lvl=2},
    Fragmentation = {'Wind','Lightning', Fusion={3,'Light'}, Distortion={2,'Distortion'}, lvl=2},
    Distortion = {'Ice','Water', Gravitation={3,'Darkness'}, Fusion={2,'Fusion'}, lvl=2},
    Fusion = {'Fire','Light', Fragmentation={3,'Light'}, Gravitation={2,'Gravitation'}, lvl=2},
    Compression = {'Darkness', Transfixion={1,'Transfixion'}, Detonation={1,'Detonation'}, lvl=1},
    Liquefaction = {'Fire', Impaction={2,'Fusion'}, Scission={1,'Scission'}, lvl=1},
    Induration = {'Ice', Reverberation={2,'Fragmentation'}, Compression={1,'Compression'}, Impaction={1,'Impaction'}, lvl=1},
    Reverberation = {'Water', Induration={1,'Induration'}, Impaction={1,'Impaction'}, lvl=1},
    Transfixion = {'Light', Scission={2,'Distortion'}, Reverberation={1,'Reverberation'}, Compression={1,'Compression'}, lvl=1},
    Scission = {'Earth', Liquefaction={1,'Liquefaction'}, Reverberation={1,'Reverberation'}, Detonation={1,'Detonation'}, lvl=1},
    Detonation = {'Wind', Compression={2,'Gravitation'}, Scission={1,'Scission'}, lvl=1},
    Impaction = {'Lightning', Liquefaction={1,'Liquefaction'}, Detonation={1,'Detonation'}, lvl=1},
}

chainbound = {}
chainbound[1] = L{'Compression','Liquefaction','Induration','Reverberation','Scission'}
chainbound[2] = L{'Gravitation','Fragmentation','Distortion'} + chainbound[1]
chainbound[3] = L{'Light','Darkness'} + chainbound[2]

local aeonic_weapon = {
    [20515] = 'Godhands',
    [20594] = 'Aeneas',
    [20695] = 'Sequence',
    [20843] = 'Chango',
    [20890] = 'Anguta',
    [20935] = 'Trishula',
    [20977] = 'Heishi Shorinken',
    [21025] = 'Dojikiri Yasutsuna',
    [21082] = 'Tishtrya',
    [21147] = 'Khatvanga',
    [21485] = 'Fomalhaut',
    [21694] = 'Lionheart',
    [21753] = 'Tri-edge',
    [22117] = 'Fail-Not',
    [22131] = 'Fail-Not',
    [22143] = 'Fomalhaut'
}

initialize = function(text, settings)
    if not windower.ffxi.get_info().logged_in then
        return
    end
    if not info.job then
        local player = windower.ffxi.get_player()
        info.job = player.main_job
        info.player = player.id
    end
    local properties = L{}
    if settings.Show.timer[info.job] then
        properties:append('${timer}')
    end
    if settings.Show.step[info.job] then
        properties:append('Step: ${step} → ${name}${who}')
    end
    if settings.Show.props[info.job] then
        properties:append('[${props}] ${elements}')
    elseif settings.Show.burst[info.job] then
        properties:append('${elements}')
    end
    properties:append('${disp_info}')
    text:clear()
    text:append(properties:concat('\n'))
end
skill_props:register_event('reload', initialize)

function update_weapon()
    if not settings.Show.weapon[info.job] then
        return
    end
    local main_weapon = info.main_bag and info.main_weapon and windower.ffxi.get_items(info.main_bag, info.main_weapon).id or 0
    if main_weapon ~= 0 then
        info.aeonic = aeonic_weapon[main_weapon] or info.range and aeonic_weapon[windower.ffxi.get_items(info.range_bag, info.range).id]
        return
    end
    if not check_weapon or coroutine.status(check_weapon) ~= 'suspended' then
        check_weapon = coroutine.schedule(update_weapon, 10)
    end
end

function aeonic_am(step)
    for x=270,272 do
        if buffs[info.player][x] then
            return 272-x < step
        end
    end
    return false
end

function aeonic_prop(ability, actor)
    if ability.aeonic and (ability.weapon == info.aeonic and actor == info.player or settings.aeonic and info.player ~= actor) then
        return {ability.skillchain[1], ability.skillchain[2], ability.aeonic}
    end
    return ability.skillchain
end

function check_props(old, new)
    for k = 1, #old do
        local first = old[k]
        local combo = sc_info[first]
        for i = 1, #new do
            local second = new[i]
            local result = combo[second]
            if result then
                return unpack(result)
            end
            if #old > 3 and combo.lvl == sc_info[second].lvl then
                break
            end
        end
    end
end

function add_skills(t, abilities, active, resource, AM)
    local tt = {{},{},{},{}}
    for k=1,#abilities do
        local ability_id = abilities[k]
        local skillchain = skills[resource][ability_id]
        if skillchain then
            local lv, prop, aeonic = check_props(active, aeonic_prop(skillchain, info.player))
            if prop then
                prop = AM and aeonic or prop
                tt[lv][#tt[lv]+1] = {name=res[resource][ability_id].name, lv=lv, prop=prop}
            end
        end
    end
    for x=4,1,-1 do
        for k=#tt[x],1,-1 do
            t[#t+1] = tt[x][k]
        end
    end
    return t
end

function check_results(reson)
    local t = {}
    if settings.Show.spell[info.job] and info.job == 'SCH' then
        t = add_skills(t, {0,1,2,3,4,5,6,7}, reson.active, 'elements')
    elseif settings.Show.spell[info.job] and info.job == 'BLU' then
        t = add_skills(t, windower.ffxi.get_mjob_data().spells, reson.active, 'spells')
    elseif settings.Show.pet[info.job] and windower.ffxi.get_mob_by_target('pet') then
        t = add_skills(t, windower.ffxi.get_abilities().job_abilities, reson.active, 'job_abilities')
    end
    if settings.Show.weapon[info.job] then
        t = add_skills(t, windower.ffxi.get_abilities().weapon_skills, reson.active, 'weapon_skills', info.aeonic and aeonic_am(reson.step))
    end
    return t
end

-- the text box's lines for the rows check_results() found
function rows_text(rows, ab)
    local t = {}
    if ab and not ab.fixed then  -- the fixed bosses get only the AVOID marks, no lines on top
        t[#t+1] = absorb_text(ab)
    end
    for k=1,#rows do
        local r = rows[k]
        local line = settings.color and
            '%-16s → Lv.%d %s%-14s\\cr':format(r.name, r.lv, colors[r.prop], r.prop) or
            '%-16s → Lv.%d %-14s':format(r.name, r.lv, r.prop)
        if ab and absorb.heals(r.prop, ab) then
            line = line .. (ab.fixed and ' \\cs(255,60,60)AVOID\\cr' or ' \\cs(255,60,60)HEALS\\cr')
        end
        t[#t+1] = line
    end
    return _raw.table.concat(t, '\n')
end

-- the text box's warning for Degei / Aita: what he absorbs and which skillchains not to make
function absorb_text(ab)
    return '\\cs(255,60,60)%s absorbs %s\\cr (%s, weak to %s)\n\\cs(255,60,60)Don\'t make:\\cr %s':format(
        ab.boss, absorb.element_name(ab.element), ab.move, absorb.element_name(absorb.WEAK[ab.element]),
        table.concat(absorb.avoid(ab), ', '))
end

-- the nui window's warning (sc_nui draws it above the timer)
function absorb_model(ab)
    if ab.fixed then
        return {boss=ab.boss, avoid=ab.fixed, fixed=true}
    end
    return {boss=ab.boss, element=ab.element, element_name=absorb.element_name(ab.element), move=ab.move,
        weak=absorb.element_name(absorb.WEAK[ab.element]), avoid=absorb.avoid(ab)}
end

function colorize(t)
    local temp
    if settings.color then
        temp = {}
        for k=1,#t do
            temp[k] = '%s%s\\cr':format(colors[t[k]], t[k])
        end
    end
    return _raw.table.concat(temp or t, ',')
end

local next_frame = os.clock()

-- true while the window should stay away: you're dead (status 2 or 3, or no HP left), or in a cutscene / NPC talk
local function in_cutscene()
    local player = windower.ffxi.get_player()
    if not player then
        return false
    end
    if player.status == 2 or player.status == 3 or (player.vitals and player.vitals.hp == 0) then
        return true
    end
    return settings.hide_in_cutscene and player.status == 4
end

function hide_display()
    skill_props:hide()
    absorb_box:hide()
    view.hide()
end

-- the move placeholder (//sc move)
function show_placeholder()
    if view.active() then
        skill_props:hide()
        view.draw({note={'Drag the window to move it.', '//sc move again when done.'}})
    else
        skill_props:update({disp_info='   --- SkillchainsRedux ---\n\n\n\nClick and drag to move display.'})
        skill_props:show()
    end
end

windower.register_event('prerender', function()
    view.tick()
    nexus.tick()
    local now = os.clock()

    if now < next_frame then
        return
    end

    next_frame = now + 0.1

    for k, v in pairs(resonating) do
        if v.times - now + 10 < 0 then
            resonating[k] = nil
        end
    end

    if visible then
        show_placeholder()
        return
    end

    if hidden then  -- //sc hide (or Nexus's Hide) until //sc show
        hide_display()
        return
    end

    local targ = test and test_target(now) or windower.ffxi.get_mob_by_target('t', 'bt')
    targ_id = targ and targ.id
    local reson = resonating[targ_id]
    if reson and reson.outsider then  -- made by someone outside the party: tracked, not shown
        reson = nil
    end
    local timer = reson and (reson.times - now) or 0
    local ab = settings.absorb and absorb.for_target(targ) or nil

    if targ and targ.hpp > 0 and timer > 0 and not in_cutscene() then
        local tm
        if not reson.closed then
            reson.rows = reson.rows or check_results(reson)
            local delay = reson.delay
            if now < delay then
                tm = {kind='wait', secs=delay - now, frac=1 - (delay - now) / math.max(delay - reson.start, 0.1)}
            else
                tm = {kind='go', secs=timer, frac=timer / math.max(reson.times - delay, 0.1)}
            end
        elseif settings.Show.burst[info.job] then
            reson.rows = {}
            tm = {kind='burst', secs=timer, frac=timer / math.max(reson.times - reson.start, 0.1)}
        else
            resonating[targ_id] = nil
            hide_display()
            return
        end
        reson.name = res[reson.res][reson.id].name
        reson.by = reson.by or actor_name(reson.actor)
        reson.who = reson.by and ' (%s)':format(reson.by) or ''
        local show_el = reson.step > 1 and settings.Show.burst[info.job]
        if view.active() then
            skill_props:hide()
            local m = {colour=settings.color, rows=reson.rows}
            if ab then
                m.absorb = absorb_model(ab)
                for _, r in ipairs(reson.rows) do r.heals = absorb.heals(r.prop, ab) end
            else
                for _, r in ipairs(reson.rows) do r.heals = nil end
            end
            if settings.Show.timer[info.job] then
                m.timer = tm
            end
            if settings.Show.step[info.job] then
                m.step, m.name, m.who = reson.step, reson.name, reson.by
            end
            if settings.Show.props[info.job] then
                if reson.bound then
                    m.bound = reson.bound
                else
                    m.props = reson.active
                end
            end
            if show_el and (settings.Show.props[info.job] or settings.Show.burst[info.job]) then
                m.elements = sc_info[reson.active[1]]
            end
            view.draw(m)
        else
            view.hide()
            reson.timer = tm.kind == 'wait' and '\\cs(255,0,0)Wait  %.1f\\cr':format(tm.secs) or
                tm.kind == 'go' and '\\cs(0,255,0)Go!   %.1f\\cr':format(tm.secs) or
                'Burst %d':format(tm.secs)
            local key = ab and (ab.element or ab.boss) or ''
            if reson.disp_key ~= key then
                reson.disp_info, reson.disp_key = nil, key
            end
            reson.disp_info = reson.disp_info or rows_text(reson.rows, ab)
            absorb_box:hide()
            reson.props = reson.props or not reson.bound and colorize(reson.active) or 'Chainbound Lv.%d':format(reson.bound)
            reson.elements = reson.elements or show_el and '(%s)':format(colorize(sc_info[reson.active[1]])) or ''
            skill_props:update(reson)
            skill_props:show()
        end
    elseif targ and targ.hpp > 0 and ab and not ab.fixed and not in_cutscene() then
        -- no chain on him yet: the warning alone, so nobody opens into a healing chain
        skill_props:hide()
        if view.active() then
            absorb_box:hide()
            view.draw({colour=settings.color, absorb=absorb_model(ab)})
        else
            view.hide()
            absorb_box:text(absorb_text(ab))
            absorb_box:show()
        end
    else
        hide_display()
    end
end)

function check_buff(t, i)
    if t[i] == true or t[i] - os.time() > 0 then
        return true
    end
    t[i] = nil
end

function chain_buff(t)
    local i = t[164] and 164 or t[470] and 470
    if i and check_buff(t, i) then
        t[i] = nil
        return true
    end
    return t[163] and check_buff(t, 163)
end

categories = S{
    'weaponskill_finish',
    'spell_finish',
    'job_ability',
    'mob_tp_finish',
    'avatar_tp_finish',
    'job_ability_unblinkable',
}

-- //sc test: a scripted chain on a pretend target, through the same display code as a real one.
-- Opener (your first weapon skill with properties), then the strongest skill the display offers
-- closes step 2 during its Go! window, then a closed Light chain for the Burst timer; and again.
TEST_ID = -1

local function test_opener()
    local ok, ab = pcall(windower.ffxi.get_abilities)
    for _, id in ipairs(ok and ab and ab.weapon_skills or {}) do
        if skills.weapon_skills[id] and res.weapon_skills[id] then
            return id
        end
    end
    return 32  -- Fast Blade
end

function test_target(now)
    local reson = resonating[TEST_ID]
    if now >= test.next then
        if test.phase == 0 or test.phase == 3 then
            if test.boss then  -- //sc test degei: a different TP move each loop
                local moves = {'Flaming Kick', 'Fulminous Smash', 'Eroding Flesh', 'Icy Grasp', 'Flashflood'}
                test.move = test.move % #moves + 1
                absorb.set(TEST_ID, 'Degei', moves[test.move])
            end
            local id = test_opener()
            local ws = skills.weapon_skills[id]
            apply_properties(TEST_ID, 'weapon_skills', id, aeonic_prop(ws, info.player), ws.delay or 3, 1)
            test.phase, test.next = 1, now + (ws.delay or 3) + 2.5
        elseif test.phase == 1 then
            local rows = reson and not reson.closed and check_results(reson) or {}
            local r = rows[1]
            local id = r and res.weapon_skills:with('name', r.name)
            id = id and id.id or 33
            apply_properties(TEST_ID, 'weapon_skills', id, {r and r.prop or 'Liquefaction'}, 3, 2, false)
            test.phase, test.next = 2, now + 5.5
        else
            apply_properties(TEST_ID, 'weapon_skills', reson and reson.id or 42, {'Light'}, 3, 3, true)
            test.phase, test.next = 3, now + 9
        end
    end
    return {id=TEST_ID, hpp=100, name=test.name}
end

function apply_properties(target, resource, action_id, properties, delay, step, closed, bound)
    local clock = os.clock()
    resonating[target] = {
        res=resource,
        id=action_id,
        active=properties,
        start=clock,
        delay=clock+delay,
        times=clock+delay+8-step,
        step=step,
        closed=closed,
        bound=bound,
        actor=chain_actor,
        outsider=chain_outsider,
    }
    if target == targ_id then
        next_frame = clock
    end
end

function action_handler(act)
    local actionpacket = ActionPacket.new(act)
    local category = actionpacket:get_category_string()

    if not categories:contains(category) or act.param == 0 then
        return
    end

    local actor = actionpacket:get_id()
    chain_actor = actor  -- apply_properties keeps it, so the window can say whose step it was
    chain_outsider = settings.party_only and not in_party(actor) or nil
    local target = actionpacket:get_targets()()
    local action = target:get_actions()()
    local message_id = action:get_message_id()
    local add_effect = action:get_add_effect()
    --local basic_info = action:get_basic_info()
    local param, resource, action_id, interruption, conclusion = action:get_spell()
    local ability = skills[resource] and skills[resource][action_id]

    if add_effect and conclusion and skillchain_ids:contains(add_effect.message_id) then
        local skillchain = add_effect.animation:ucfirst()
        local level = sc_info[skillchain].lvl
        local reson = resonating[target.id]
        local delay = ability and ability.delay or 3
        local step = (reson and reson.step or 1) + 1

        if level == 3 and reson and ability then
            level = check_props(reson.active, aeonic_prop(ability, actor))
        end

        local closed = step > 5 or level == 4

        apply_properties(target.id, resource, action_id, {skillchain}, delay, step, closed)
    elseif ability and (message_ids:contains(message_id) or message_id == 2 and buffs[actor] and chain_buff(buffs[actor])) then
        apply_properties(target.id, resource, action_id, aeonic_prop(ability, actor), ability.delay or 3, 1)
    elseif message_id == 529 then
        apply_properties(target.id, resource, action_id, chainbound[param], 2, 1, false, param)
    elseif message_id == 100 and buff_dur[param] then
        buffs[actor] = buffs[actor] or {}
        buffs[actor][param] = buff_dur[param] + os.time()
    end
    chain_actor, chain_outsider = nil, nil
end

-- true for you, anyone in your party (trusts included) and any of their pets
function in_party(id)
    if not id or id == info.player then
        return true
    end
    local party = windower.ffxi.get_party()
    if not party then
        return false
    end
    for i = 0, 5 do
        local member = party['p' .. i]
        local mob = member and member.mob
        if mob then
            if mob.id == id then
                return true
            end
            local pet = mob.pet_index and mob.pet_index > 0 and windower.ffxi.get_mob_by_index(mob.pet_index)
            if pet and pet.id == id then
                return true
            end
        end
    end
    return false
end

-- whose weapon skill (or pet move, or spell) made a step: their name, or nil for your own
function actor_name(id)
    if not id or id == info.player then
        return nil
    end
    local mob = windower.ffxi.get_mob_by_id(id)
    return mob and mob.name or nil
end

ActionPacket.open_listener(action_handler)

windower.register_event('incoming chunk', function(id, data)
    if id == 0x29 and data:unpack('H', 25) == 206 and data:unpack('I', 9) == info.player then
        buffs[info.player][data:unpack('H', 13)] = nil
    elseif id == 0x50 and data:byte(6) == 0 then
        info.main_weapon = data:byte(5)
        info.main_bag = data:byte(7)
        update_weapon()
    elseif id == 0x50 and data:byte(6) == 2 then
        info.range = data:byte(5)
        info.range_bag = data:byte(7)
        update_weapon()
    elseif id == 0x63 and data:byte(5) == 9 then
        local set_buff = {}
        for n=1,32 do
            local buff = data:unpack('H', n*2+7)
            if buff_dur[buff] or buff > 269 and buff < 273 then
                set_buff[buff] = true
            end
        end
        buffs[info.player] = set_buff
    end
end)

windower.register_event('addon command', function(cmd, ...)
    if nexus.command(cmd, ...) then
        return
    end
    cmd = cmd and cmd:lower()
    local args = {...}
    local a1 = args[1] and args[1]:lower()
    if cmd == 'move' then
        visible = not visible
        if visible then
            show_placeholder()
        else
            hide_display()
            next_frame = os.clock()
        end
    elseif cmd == 'ui' then
        if a1 == 'nui' or a1 == 'text' then
            settings.ui = a1
            config.save(settings)
            windower.add_to_chat(207, '%s: switching to the %s; reloading.':format(_addon.name, a1 == 'nui' and 'nui window' or 'text box'))
            windower.send_command('lua reload skillchainsredux')
        else
            windower.add_to_chat(207, '%s: %s':format(_addon.name, view.describe()))
        end
    elseif cmd == 'scale' then
        if a1 == 'ui' or a1 == 'one' or tonumber(a1) and tonumber(a1) >= 0.5 and tonumber(a1) <= 4 then
            settings.nui.scale = a1
            config.save(settings)
            view.rescreen()
            next_frame = os.clock()
        elseif a1 then
            return error('scale takes ui, one or a number from 0.5 to 4.')
        end
        windower.add_to_chat(207, '%s: scale %s (%.2f)':format(_addon.name, tostring(settings.nui.scale), (view.scale_factor())))
    elseif cmd == 'mouse' then
        if a1 == 'ui' or a1 == 'window' then
            settings.nui.mouse = a1
            config.save(settings)
        elseif a1 then
            return error('mouse takes ui or window.')
        end
        windower.add_to_chat(207, '%s: mouse coordinates read as %s px.':format(_addon.name, settings.nui.mouse))
    elseif cmd == 'lock' or cmd == 'unlock' then
        settings.nui.lock = cmd == 'lock'
        config.save(settings)
        windower.add_to_chat(207, '%s: window %s.':format(_addon.name, settings.nui.lock and 'locked' or 'unlocked'))
    elseif cmd == 'pos' then
        local x, y = tonumber(args[1]), tonumber(args[2])
        if x and y then
            settings.nui.x, settings.nui.y = math.floor(x), math.floor(y)
            config.save(settings)
            view.place()
        end
        windower.add_to_chat(207, '%s: window at %d, %d.':format(_addon.name, settings.nui.x, settings.nui.y))
    elseif cmd == 'show' or cmd == 'hide' or cmd == 'toggle' then
        if cmd == 'toggle' then
            hidden = not hidden
        else
            hidden = cmd == 'hide'
        end
        settings.shown = not hidden
        config.save(settings)
        next_frame = os.clock()
        windower.add_to_chat(207, '%s: display %s.':format(_addon.name, hidden and 'hidden until //sc show' or 'shown'))
    elseif cmd == 'test' then
        if test then
            test = nil
            resonating[TEST_ID] = nil
            absorb.clear(TEST_ID)
            hide_display()
        else
            visible = nil
            local fixed_name
            for name in pairs(absorb.FIXED) do
                if a1 == name:lower() then fixed_name = name end
            end
            test = {phase=0, next=0, boss=a1 == 'degei' or a1 == 'aita', move=0, name=fixed_name}
        end
        next_frame = os.clock()
        windower.add_to_chat(207, '%s: test mode %s.':format(_addon.name, not test and 'off' or test.boss and
            'on: a pretend chain on a pretend Degei, a different TP move each loop (//sc test again to stop)' or
            test.name and 'on: a pretend chain on a pretend %s (//sc test again to stop)':format(test.name) or
            'on: a pretend chain plays on a loop (//sc test again to stop)'))
    elseif cmd == 'absorb' then
        if a1 == 'on' or a1 == 'off' then
            settings.absorb = a1 == 'on'
        elseif not a1 then
            settings.absorb = not settings.absorb
        else
            return error('absorb takes on or off.')
        end
        config.save(settings)
        if not settings.absorb then absorb.clear() end
        next_frame = os.clock()
        windower.add_to_chat(207, '%s: Sortie boss warnings %s.':format(_addon.name, settings.absorb and 'on' or 'off'))
    elseif cmd == 'party' then
        if a1 == 'on' or a1 == 'off' then
            settings.party_only = a1 == 'on'
        elseif not a1 then
            settings.party_only = not settings.party_only
        else
            return error('party takes on or off.')
        end
        config.save(settings)
        next_frame = os.clock()
        windower.add_to_chat(207, '%s: %s.':format(_addon.name, settings.party_only and
            'showing only chains your party makes (you, party members, trusts, pets)' or 'showing everyone\'s chains'))
    elseif cmd == 'cutscene' then
        settings.hide_in_cutscene = not settings.hide_in_cutscene
        config.save(settings)
        windower.add_to_chat(207, '%s: hide in cutscenes and events %s.':format(_addon.name, settings.hide_in_cutscene and 'on' or 'off'))
    elseif cmd == 'save' then
        local arg = ... and ...:lower() == 'all' and 'all'
        config.save(settings, arg)
        windower.add_to_chat(207, '%s: settings saved to %s character%s.':format(_addon.name, arg or 'current', arg and 's' or ''))
    elseif default.Show[cmd] then
        if not default.Show[cmd][info.job] then
            return error('unable to set %s on %s.':format(cmd, info.job))
        end
        local key = settings.Show[cmd][info.job]
        if not key then
            settings.Show[cmd]:add(info.job)
        else
            settings.Show[cmd]:remove(info.job)
        end
        config.save(settings)
        config.reload(settings)
        windower.add_to_chat(207, '%s: %s info will no%s be displayed on %s.':format(_addon.name, cmd, key and ' longer' or 'w', info.job))--'t' or 'w'
    elseif type(default[cmd]) == 'boolean' then
        settings[cmd] = not settings[cmd]
        windower.add_to_chat(207, '%s: %s %s':format(_addon.name, cmd, settings[cmd] and 'on' or 'off'))
        for _, reson in pairs(resonating) do  -- redraw the cached text with the new colours
            reson.disp_info, reson.props, reson.elements = nil, nil, nil
        end
        next_frame = os.clock()
    elseif cmd == 'eval' then
        assert(loadstring(table.concat({...}, ' ')))()
    else
        windower.add_to_chat(207, '%s: valid commands [save | move | burst | weapon | spell | pet | props | step | timer | color | aeonic]':format(_addon.name))
        windower.add_to_chat(207, '%s: window [ui [nui|text] | scale ui|one|<n> | lock | unlock | pos <x> <y> | mouse ui|window | cutscene | party | show | hide | test [degei|dhartok|gartell|...] | absorb]':format(_addon.name))
    end
end)

windower.register_event('job change', function(job, lvl)
    job = res.jobs:with('id', job).english_short
    if job ~= info.job then
        info.job = job
        config.reload(settings)
        hidden = not settings.shown
    end
end)

windower.register_event('zone change', function()
    resonating = {}
    absorb.clear()
end)

windower.register_event('action', function(act)
    if settings.absorb then
        absorb.action(act)
    end
end)

windower.register_event('load', function()
    if windower.ffxi.get_info().logged_in then
        local equip = windower.ffxi.get_items('equipment')
        info.main_weapon = equip.main
        info.main_bag = equip.main_bag
        info.range = equip.range
        info.range_bag = equip.range_bag
        update_weapon()
        buffs[info.player] = {}
    end
end)

windower.register_event('mouse', function(kind, x, y, delta, blocked)
    if blocked then
        return
    end
    return view.mouse(kind, x, y)
end)

windower.register_event('unload', function()
    nexus.unload()
    view.stop()
    if check_weapon then coroutine.close(check_weapon) end
end)

windower.register_event('login', function()
    hidden = not settings.shown  -- the config lib has loaded this character's settings by now
    view.place()
end)

view.init(settings)  -- nui starts from prerender once the game's renderer is up; the text box shows until then
nexus.setup{
    nui = function() return view.module() end,
    nui_name = 'skillchainsrdx',  -- the DLL's name on nui's shared hook (15 characters at most)
    rects = function()
        local x, y, w, h, f = view.box()
        return x and {nexus.box(x, y, w, h, f)} or {}
    end,
    state = function() return {shown = not hidden, locked = settings.nui.lock} end,
    verbs = {show = 'show', hide = 'hide', toggle = 'toggle', lock = 'lock', unlock = 'unlock'},
}
windower.add_to_chat(207, '[%s] v%s%s  -  //sc help for commands':format(_addon.name, _addon.version, view.loaded() and ' (nui)' or ''))

windower.register_event('logout', function()
    hide_display()
    if check_weapon then coroutine.close(check_weapon) end
    check_weapon = nil
    info = {}
    resonating = {}
    buffs = {}
end)
