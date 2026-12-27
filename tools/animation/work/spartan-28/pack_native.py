"""Publish complete native_run.gd samples for a skill beside its live web source."""
import argparse
import base64
import gzip
import hashlib
import json
import re
from math import ceil, hypot
from pathlib import Path
import shutil
import subprocess
import sys


HERE = Path(__file__).resolve().parent
ANIMATION = HERE.parents[1]
PROJECT = ANIMATION.parents[1]
OUT = ANIMATION / 'outputs/native-godot'
WEB = ANIMATION / 'vfx-web/outputs'
WEB_SKILLS = json.loads((ANIMATION/'web-source-inventory.json').read_text('utf8'))['skills']
FPS = 20
SWORD_WEB = PROJECT / 'assets/presentation/fx/common-sword-web'
GUARD_WEB = PROJECT / 'assets/presentation/fx/common-guard-web'
JUMP_WEB = PROJECT / 'assets/presentation/fx/common-jump-web'
WEB_COMMON = ('000','001','002','003')
REMAINING = PROJECT/'assets/presentation/fx/remaining-ninja'
EXTRA_SCENES = {'110':{'-empty':'对蓄气 · 无来袭','-orb':'对基础波 · 替身'},
                '133':{'-empty':'对蓄气 · 无来袭','-loss':'后续回合 · 分身中箭','-mirror-loss':'镜像后续 · 分身中箭'},
                '120':{'-heavy':'对蓄势重击'}}
CHARGE_WEB = PROJECT / 'assets/presentation/fx/charge-web'
POTION = PROJECT / 'assets/presentation/fx/potion'
DIG = PROJECT / 'assets/presentation/fx/dig-web'
BOW = PROJECT / 'assets/presentation/fx/crossbow-web'
GUARD = PROJECT / 'assets/presentation/fx/guard-web'
SPIKES = PROJECT / 'assets/presentation/fx/spiked-shield-web/source.json'
LIFESTEAL = PROJECT / 'assets/presentation/fx/lifesteal-web'
WALL = PROJECT / 'assets/presentation/fx/shield-wall-web/source.json'
TRAP = PROJECT / 'assets/presentation/fx/trap-web'
PALISADE = PROJECT / 'assets/presentation/fx/wall-web/source.json'
POWER = PROJECT / 'assets/presentation/fx/spartan-power-web'
POWER_SPEARS = ('awakened-idle','awakened-ward','awakened-strike')
SAIYAN = PROJECT / 'assets/presentation/fx/saiyan-web'
SHIELD_MELEE = PROJECT / 'assets/presentation/fx/shield-melee-web'
POTION_IMAGES = ['shield.webp', *(f'potion-{cel}.webp' for cel in
                 ('ready', 'lift', 'sip', 'sip-low', 'lift-empty', 'ready-empty'))]
SOKIDAN = PROJECT / 'assets/presentation/fx/sokidan'
SOLAR = PROJECT / 'assets/presentation/fx/solar/source.json'
FLIGHT = PROJECT / 'assets/presentation/fx/flight/source.json'
KAME = PROJECT / 'assets/presentation/fx/kame/source.json'
RASHOMON = PROJECT / 'assets/presentation/fx/rashomon/source.json'
KIKOHO = PROJECT / 'assets/presentation/fx/kikoho/source.json'
SPIRIT = PROJECT / 'assets/presentation/fx/spirit'
BIJUU = PROJECT / 'assets/presentation/fx/bijuu'
METEOR = PROJECT / 'assets/presentation/fx/meteor'
SWORD = PROJECT / 'assets/presentation/fx/sword-field'
SUN = PROJECT / 'assets/presentation/fx/sunlight'
BATTLE = 'games/xubodang/classic/battle/'
SOURCE_HDR = [BATTLE + 'source_hdr_' + name for name in
              ('bloom.gd', 'bloom.gdshader', 'proxy.gdshader', 'transport.gdshaderinc')]
TRACED_HOLDS = {
    '122': ('flight','FlightWeb',241,'anime-flight'),
    '132': ('kikoho','KikohoWeb',289,'anime-tri'),
}
POSE_BANKS = {
    '123': ('assets/rigs/martial_kame.json', 'KameWeb', 269),
    '131': ('assets/rigs/ninja_rashomon.json', 'Rashomon', 151),
    '140': ('assets/rigs/martial_spirit.json', 'SpiritWeb', 395),
}
RUNTIME = {
    '010': [(POTION/name).relative_to(PROJECT).as_posix() for name in ('source.json', 'ward.webp', *POTION_IMAGES)]
           + ['assets/rigs/spartan_potion.json', 'assets/rigs/ninja_potion.json', BATTLE+'duel_body.gd',
              BATTLE+'native_engagement.gd', BATTLE+'battle_arena.gd', BATTLE+'potion_effect.gd',
              BATTLE+'potion_prop.gd', BATTLE+'potion_glow.gdshader', BATTLE+'web_atlas.gdshader',
              BATTLE+'web_lines.gdshader', BATTLE+'source_hdr_scene.gdshader', *SOURCE_HDR],
    '011': [(DIG/name).relative_to(PROJECT).as_posix() for name in
            ('source.json','dig.webp','dig-recover.webp','floor-pit.webp','fx-dust.webp')]
           + ['assets/rigs/spartan_dig.json','assets/rigs/ninja_dig.json',BATTLE+'duel_body.gd',
              BATTLE+'native_engagement.gd',BATTLE+'battle_arena.gd',BATTLE+'dig_effect.gd',
              BATTLE+'shovel_prop.gd',BATTLE+'web_atlas.gdshader',BATTLE+'web_atlas_depth.gdshader',
              BATTLE+'source_hdr_scene.gdshader',*SOURCE_HDR],
    '012': [(BOW/name).relative_to(PROJECT).as_posix() for name in
            ('source.json','crossbow-load.webp','crossbow.webp','crossbow-empty.webp','hit.png',
             'block.png','bolt.png','bolt-bare.png')]
           + ['assets/rigs/spartan_crossbow.json','assets/rigs/ninja_crossbow.json',BATTLE+'duel_body.gd',BATTLE+'duel_fighter.gd',
              BATTLE+'native_engagement.gd',BATTLE+'battle_arena.gd',BATTLE+'crossbow_effect.gd',
              BATTLE+'crossbow_prop.gd',BATTLE+'crossbow_path.gd',BATTLE+'web_atlas.gdshader',
              BATTLE+'web_silhouette.gdshader',BATTLE+'web_atlas_depth.gdshader',
              BATTLE+'source_hdr_scene.gdshader',*SOURCE_HDR],
    '013': ['assets/presentation/fx/guard-web/source.json','assets/presentation/fx/crossbow-web/reflect-parry.png',
            'assets/presentation/fx/potion/shield.webp','assets/presentation/fx/potion/ward.webp',
            'assets/rigs/spartan_guard.json','assets/rigs/ninja_guard.json',
            BATTLE+'guard_effect.gd',BATTLE+'guard_prop.gd',BATTLE+'potion_effect.gd'],
    '031': [(METEOR/name).relative_to(PROJECT).as_posix() for name in ('source.json', 'native.json', 'buffers.bin')]
           + [BATTLE+'arena_effects.gd', BATTLE+'battle_arena.gd', BATTLE+'native_engagement.gd', *SOURCE_HDR,
              *(BATTLE+f'meteor_{part}.gd' for part in ('effect', 'round', 'path')),
              *(BATTLE+f'meteor_{part}.gdshader' for part in (*range(6), 'ground'))],
    '033': [(SWORD/name).relative_to(PROJECT).as_posix() for name in ('source.json', 'steel.png', 'steel.png.import')]
           + [BATTLE+'arena_effects.gd', BATTLE+'battle_arena.gd', BATTLE+'native_engagement.gd',
              BATTLE+'duel_fighter.gd', BATTLE+'sword_field.gdshader', *SOURCE_HDR,
              *(BATTLE+f'sword_field_{part}.gd' for part in ('effect', 'round', 'path'))],
    '040': [(SUN/name).relative_to(PROJECT).as_posix() for name in
            ('source.json', 'pose-study.json', 'sword-ready.webp', 'sword-strike.webp')]
           + ['assets/rigs/spartan_sunlight.json', 'assets/rigs/ninja_sunlight.json', BATTLE+'duel_body.gd',
              BATTLE+'native_engagement.gd', BATTLE+'sunlight.gdshader', BATTLE+'sunlight_effect.gd',
              BATTLE+'sunlight_sword.gd', BATTLE+'sunlight_particles.gd', BATTLE+'sunlight_batch.gdshader',
              BATTLE+'sunlight_ground.gdshader', BATTLE+'sunlight_particle_canvas.gdshader', *SOURCE_HDR],
    '111': ['assets/rigs/ninja_amaterasu.json', BATTLE+'amaterasu_effect.gd',BATTLE+'duel_body.gd',BATTLE+'amaterasu_eye.gdshader',
            BATTLE+'amaterasu_volume.gdshader',BATTLE+'amaterasu_ground.gdshader',BATTLE+'amaterasu_tails.gdshader',
            'assets/presentation/fx/amaterasu/v7-flow.bin','assets/presentation/fx/amaterasu/eye-input.png'],
    '112': ['assets/rigs/martial_sokidan.json', BATTLE+'sokidan_effect.gd', BATTLE+'sokidan_path.gd'],
    '120': [SOLAR.relative_to(PROJECT).as_posix(), BATTLE+'solar_effect.gd',
            BATTLE+'solar_optical.gdshader', BATTLE+'solar_ray.gdshader',BATTLE+'native_engagement.gd',
            *(f'assets/rigs/martial_{name}.json' for name in ('run','retreat','light','light_miss')),
            'tools/rig/bake_martial_approach.py','tools/animation/work/spartan-28/martial-approach-original/source.json'],
    '122': [FLIGHT.relative_to(PROJECT).as_posix(), BATTLE+'flight_effect.gd', BATTLE+'web_particle.gdshader'],
    '123': [KAME.relative_to(PROJECT).as_posix(), 'assets/presentation/fx/kame/frames.bin',
            'assets/presentation/fx/kame/material.json', BATTLE+'kame_web_effect.gd', *SOURCE_HDR,
            *(BATTLE+f'kame_{part}.gdshader' for part in ('add', 'blend', 'surface'))],
    '131': [RASHOMON.relative_to(PROJECT).as_posix(), BATTLE+'rashomon_effect.gd', BATTLE+'rashomon_gate.gdshader',BATTLE+'rashomon_shadow.gdshader',BATTLE+'rashomon_model.gd',
            BATTLE+'rashomon_dust.gdshader', BATTLE+'bo_projectile.gd', BATTLE+'ranged_engagement.gd', BATTLE+'crossbow_effect.gd'],
    '132': [KIKOHO.relative_to(PROJECT).as_posix(), BATTLE+'kikoho_effect.gd', *SOURCE_HDR,
            *(BATTLE+f'kikoho_{part}.gdshader' for part in ('volume', 'ground', 'cut', 'rock'))],
    '140': [(SPIRIT/name).relative_to(PROJECT).as_posix() for name in ('source.json', 'native.json', 'buffers.bin')]
           + [BATTLE+'spirit_web_effect.gd', BATTLE+'spirit_path.gd', BATTLE+'spirit_ground.gdshader', *SOURCE_HDR,
              *(BATTLE+f'spirit_{i}.gdshader' for i in range(14))],
    '142': [(BIJUU/name).relative_to(PROJECT).as_posix() for name in ('source.json', 'buffers.bin', 'sun-wolf.png', 'inflow.png')] + ['tools/rig/bake_bijuu_inflow.cjs']
           + [BATTLE+'bijuu_effect.gd', BATTLE+'bijuu_path.gd', *SOURCE_HDR,
              *(BATTLE+f'bijuu_{part}.gdshader' for part in ('volume', 'rock', 'paint', 'form', 'inflow'))],
}
for move in ('021','023'):
    RUNTIME[move] = [
        *(f'assets/presentation/fx/shield-melee-web/fx-{name}.webp' for name in ('charge','dust','slash','hit','parry')),
        'assets/presentation/fx/shield-melee-web/source.json','assets/presentation/fx/potion/shield.webp',
        'assets/presentation/props/shield.png','assets/presentation/props/shield-outline.json',
        'assets/presentation/fx/potion/ward.webp','assets/rigs/spartan_shield_melee.json','assets/rigs/ninja_shield_melee.json',
        *(BATTLE+name for name in ('shield_melee_effect.gd','shield_melee_prop.gd','web_source_sheet.gd',
          'native_engagement.gd','battle_arena.gd','duel_body.gd','duel_fighter.gd','web_pose_anchor.gd','potion_effect.gd',
          'web_atlas.gdshader','source_hdr_scene.gdshader')), *SOURCE_HDR]
RUNTIME['020'] = [path for path in RUNTIME['013'] if not path.endswith('reflect-parry.png')] + [
    SPIKES.relative_to(PROJECT).as_posix(), BATTLE+'spiked_shield_effect.gd', BATTLE+'duel_body.gd', BATTLE+'native_engagement.gd',
    BATTLE+'battle_arena.gd', BATTLE+'web_atlas.gdshader', BATTLE+'source_hdr_scene.gdshader', *SOURCE_HDR,
    'games/xubodang/classic/rules/duel_rules.gd', BATTLE+'rule_feedback_round.gd', BATTLE+'rule_feedback_effect.gd',
    *((SPIKES.parent/k).relative_to(PROJECT).as_posix() for k in ('glow.png','ray.png','heart.png'))]
for move in ('010','012','013','020','021','023'):
    for dependency in ('web_pose_anchor.gd','duel_fighter.gd','source_spikes.gd'):
        if BATTLE+dependency not in RUNTIME[move]:
            RUNTIME[move].append(BATTLE+dependency)
RUNTIME['022'] = RUNTIME['021'] + [
    *((LIFESTEAL/name).relative_to(PROJECT).as_posix() for name in ('source.json','fx-aura.webp','fx-dust.webp','fx-slash.webp')),
    'assets/rigs/spartan_lifesteal.json','assets/rigs/ninja_lifesteal.json', BATTLE+'lifesteal_effect.gd',
    SPIKES.relative_to(PROJECT).as_posix(), (SPIKES.parent/'heart.png').relative_to(PROJECT).as_posix(),
    'games/xubodang/classic/rules/duel_rules.gd', BATTLE+'rule_feedback_round.gd', BATTLE+'rule_feedback_effect.gd']
RUNTIME['030'] = RUNTIME['012'] + [path for path in RUNTIME['013'] if not path.endswith('reflect-parry.png')] + [
    WALL.relative_to(PROJECT).as_posix(), (SHIELD_MELEE/'fx-dust.webp').relative_to(PROJECT).as_posix(),
    *(BATTLE+path for path in ('shield_wall_effect.gd','shield_wall_layout.gd','web_floor_sheet.gdshader','web_source_sheet.gd'))]
RUNTIME['032'] = RUNTIME['021'] + [
    BATTLE+'trap_effect.gd', 'games/xubodang/classic/rules/duel_rules.gd',
    BATTLE+'dig_effect.gd', BATTLE+'rule_feedback_round.gd', BATTLE+'rule_feedback_effect.gd',
    *((SPIKES.parent/name).relative_to(PROJECT).as_posix() for name in ('glow.png','ray.png')),
    'assets/rigs/spartan_trap.json','assets/rigs/ninja_trap.json',
    *((TRAP/name).relative_to(PROJECT).as_posix() for name in ('source.json','floor-trap.webp','fx-charge.webp','fx-dust.webp','fx-hit.webp'))]
RUNTIME['041'] = RUNTIME['012'] + [
    PALISADE.relative_to(PROJECT).as_posix(),
    *(BATTLE+n for n in ('wall_round.gd','wall_effect.gd','web_floor_sheet.gdshader','web_source_sheet.gd')),
    *((BOW/n).relative_to(PROJECT).as_posix() for n in ('palisade.webp','fx-dust.webp','wall-hit.png','wall-block.png')),
    *(f'assets/rigs/{actor}_{motion}.json' for actor in ('spartan','ninja') for motion in ('wall_build','wallbow'))]
RUNTIME['042'] = [
    *(BATTLE+n for n in ('spartan_power_effect.gd','spartan_power_prop.gd','web_source_sheet.gd',
                         'native_engagement.gd','battle_arena.gd','duel_body.gd','duel_fighter.gd',
                         'web_pose_anchor.gd','web_atlas.gdshader','source_hdr_scene.gdshader')), *SOURCE_HDR,
    'assets/presentation/fx/potion/shield.webp','assets/rigs/spartan_spartan_power.json','assets/rigs/ninja_spartan_power.json',
    BATTLE+'source_spikes.gd',
    *((POWER/n).relative_to(PROJECT).as_posix() for n in ('source.json','helmet.png','fx-aura.webp',
                                                        *(k+'-spear.png' for k in POWER_SPEARS)))]
COMMON_RUNTIME = [*(BATTLE+n for n in ('native_engagement.gd','battle_arena.gd','duel_body.gd',
    'duel_fighter.gd','web_source_sheet.gd','web_pose_anchor.gd','web_atlas.gdshader')), *SOURCE_HDR]
RUNTIME['000'] = [*COMMON_RUNTIME,
    *(BATTLE+n for n in ('common_sword_effect.gd','common_sword_prop.gd','sunlight_sword.gd',
                         'shield_melee_effect.gd','melee_engagement.gd')),
    'assets/rigs/spartan_common_sword.json','assets/rigs/ninja_common_sword.json',
    *((SWORD_WEB/n).relative_to(PROJECT).as_posix() for n in ('source.json','sword-idle.webp','sword-ready.webp',
        'sword-strike.webp','sword-run-a.webp','sword-run-b.webp','fx-hit.webp','fx-slash.webp','fx-ward.webp'))]
RUNTIME['001'] = [*COMMON_RUNTIME, BATTLE+'common_jump_effect.gd',
    'assets/rigs/spartan_common_jump.json','assets/rigs/ninja_common_jump.json',
    'assets/presentation/fx/common-jump-web/source.json','assets/presentation/fx/common-jump-web/fx-dust.webp']
RUNTIME['002'] = [*COMMON_RUNTIME, BATTLE+'common_guard_effect.gd',BATTLE+'common_guard_prop.gd',
    BATTLE+'potion_effect.gd','assets/rigs/spartan_common_guard.json','assets/rigs/ninja_common_guard.json',
    'assets/presentation/fx/potion/shield.webp','assets/presentation/fx/shield-melee-web/fx-hit.webp',
    'assets/presentation/fx/common-guard-web/source.json']
RUNTIME['003'] = [
    *(BATTLE+n for n in ('charge_web_effect.gd','charge_web_0.gdshader','charge_web_1.gdshader',
                         'charge_web_actor.gdshader','web_pose_anchor.gd','native_engagement.gd',
                         'battle_arena.gd','duel_body.gd','duel_fighter.gd')), *SOURCE_HDR,
    'assets/rigs/spartan_charge_web.json','assets/rigs/ninja_charge_web.json',
    'assets/rigs/martial_charge_web.json','assets/rigs/martial_charge.json',
    'tools/rig/bake_power_charge.py','tools/animation/work/spartan-28/power-charge-original/source.json',
    *((CHARGE_WEB/n).relative_to(PROJECT).as_posix() for n in ('source.json','field.png','buffers.bin'))]
RUNTIME['141'] = [
    *(BATTLE+n for n in ('saiyan_effect.gd','saiyan_prop.gd','web_source_sheet.gd','web_pose_anchor.gd',
                         'native_engagement.gd','battle_arena.gd','duel_body.gd','duel_fighter.gd',
                         'web_atlas.gdshader','web_rear_sheet.gdshader','source_hdr_scene.gdshader')), *SOURCE_HDR,
    'assets/rigs/martial_saiyan.json',
    *((SAIYAN/n).relative_to(PROJECT).as_posix() for n in ('source.json','hair-idle.png','hair-charge.png','aura.png','hit.webp'))]
VIEWS = {
    '': '左侧施放', '-mirror': '右侧施放', '-both': '双方施放',
    '-clean': '仅动作 · 隐藏特效', '-oblique': '斜机位 · 30°',
}
BOW_VIEWS = {'-guard':'对爱心盾 · 格挡', '-evade':'对跳跃 · 落空'}
RUSH_VIEWS = {'-dig':'对挖地 · 落空', '-stacked':'对三层盾 · 格挡'}
SPIKE_VIEWS = {'-counter':'保留三层盾 · 反伤','-mirror-counter':'右侧反伤'}
DRAIN_VIEWS = {'-drain':'后续回合 · 蓄力一击回血'}
WALL_VIEWS = {'-retained':'保留三层盾','-retained-arrows':'三层盾 · 来箭','-mirror-retained-arrows':'右侧三层盾 · 来箭'}
TRAP_VIEWS = {'-trigger':'来袭触发','-mirror-trigger':'右侧触发'}
WALLSHOT_VIEWS = {'-wallshot':'后续回合 · 俯射','-mirror-wallshot':'右侧俯射',
                  '-guard-wallshot':'俯射 · 爱心盾格挡','-evade-wallshot':'俯射 · 跳跃躲避'}
COMMON_VIEWS = {'-spartan':'斯巴达舞装','-ninja':'忍者舞装'}
for skill in ('110','133'):
    RUNTIME[skill] = [BATTLE+n for n in ('native_engagement.gd','battle_arena.gd','duel_body.gd',
        'web_source_clock.gd','web_source_sheet.gd','web_atlas.gdshader','clone_group.gd',
        'clone_web_effect.gd' if skill=='133' else 'substitution_web_effect.gd')]
    RUNTIME[skill].extend(['assets/rigs/martial_remaining_web.json',
                           'assets/presentation/fx/remaining-ninja/source.json'])
RUNTIME['110'].extend(['assets/presentation/fx/substitution/back.png','assets/presentation/fx/substitution/front.png',
                       'assets/presentation/fx/remaining-ninja/wood.png','assets/presentation/fx/remaining-ninja/fx-hit.webp'])
RUNTIME['133'].append('assets/presentation/fx/remaining-ninja/fx-smoke.webp')
SKILLS = {
    '000': {
        'costume':'martial',
        'note':'原网页剑击候选。按原姿态点持剑，剑尖与实机目标接触。三套舞装的常规普攻另列。',
        'phases':[[.5,'预备'],[.65,'前冲'],[1.15,'接近'],[1.3,'挥剑'],[1.35,'接触'],[1.65,'撤回'],[2.2,'归位'],[4,'复位']],
    },
    '001': {
        'costume':'martial',
        'note':'网页地面起跳候选。沿用闪避、腾空和两次扬尘，单侧场景对手按实际弩箭时机发射。三套常规跳跃另列。',
        'phases':[[.65,'闪避'],[.8,'离地扬尘'],[1.3,'最高点'],[1.85,'落地扬尘'],[2,'站稳'],[4,'复位']],
    },
    '002': {
        'costume':'martial',
        'note':'原网页持盾候选。举盾和盾缘闪光取自原素材。龙珠舞装的常规徒手格挡另列。',
        'phases':[[.6,'举盾'],[.65,'持盾'],[2.35,'收势'],[2.4,'撤盾'],[4,'复位']],
    },
    '003': {
        'costume':'martial',
        'note':'武道按原作者五张动作格重做，额前交叉、下拉握拳，特效取网页体积蓄气。网页忍者按背视聚气抬臂收势，斯巴达按原片压低举矛。常规档独立。',
        'phases':[[.4,'预备'],[.7,'点燃'],[.75,'风带交叉'],[.85,'白焰展开'],[1.25,'保持'],[2.15,'停蓄'],[2.2,'松手'],[2.4,'消散'],[3.1,'网页末帧']],
    },
    '010': {
        'costume': 'spartan',
        'note': '按网页姿态点适配骨架，盾、药瓶和护盾光沿用原图。网页候选固定演示来箭，实机仅在对手实际射击时出现箭矢。饮药恢复施放者的生命。',
        'phases': [[.45, '举盾'], [.65, '取药'], [.85, '举瓶'], [1, '饮药'], [1.2, '恢复'],
                   [1.55, '空瓶'], [1.9, '收瓶'], [2.1, '持盾'], [4, '回到选招']],
    },
    '011': {
        'costume': 'spartan',
        'note': '按网页姿态点适配持铲动作。坑口贴实机地面，按下沉、回升和两次扬尘对照。避难只持续本回合。',
        'phases': [[.35,'持铲'], [.5,'开坑'], [.7,'扬尘'], [1.1,'入地'], [1.7,'换势'],
                   [1.9,'出土'], [2.15,'回升'], [2.5,'归位'], [2.65,'收坑'], [4,'回到选招']],
    },
    '012': {
        'costume': 'spartan',
        'note': '手弩沿用网页原图，按实机双手和弩口定位。两侧战距不同，按射出与接触后的首个可见帧同步。原网页固定展示一名射手。',
    },
    '013': {
        'costume': 'spartan',
        'note': '原网页自动演示来箭。实机按真实选招举盾，十字弩射出、盾面折返和射手受击按各自首个可见帧同步。',
    },
    '020': {
        'costume': 'spartan',
        'note': '网页演示对方冲锋。实机升级尖刺与坚固，不增加盾数。对蓄气时没有来袭，切换到「保留三层盾」可看近战反伤。',
        'phases': [[.45,'举盾'], [.55,'展开'], [.7,'尖刺成形'], [1.55,'网页来袭'], [4,'回到选招']],
    },
    '021': {
        'costume': 'spartan',
        'note': '按网页姿态点蓄力、跑近、出拳和撤回。实机按出拳手与目标的距离决定前进幅度，沿用原充能、尘土、弧光与命中序列。',
    },
    '022': {
        'costume': 'spartan',
        'note': '原网页把嗜血与命中回血放在一次演示中。实机先取得吸血状态，后续近战才会恢复生命。',
        'phases': [[.35,'起势'], [.7,'光环'], [1.05,'起尘'], [1.5,'挥拳'], [1.6,'弧光'], [2.05,'撤回'], [2.65,'归位'], [4,'保留吸血']],
    },
    '023': {
        'costume': 'spartan',
        'note': '按网页姿态点举盾和冲锋。实机按盾缘与目标的距离决定前进幅度，盾牌保留与否取决于本回合防御结算。',
    },
    '030': {
        'costume': 'spartan',
        'note': '网页演示三面盾升起并挡箭。实机只展开已有盾，首次使用时仅取得护盾保留状态。',
    },
    '032': {
        'costume': 'spartan',
        'note': '网页演示对方冲锋。实机对蓄气时仅布设陷阱，切换到来袭场景可看触发与受伤。',
    },
    '041': {
        'costume':'spartan',
        'note':'原网页一次演示筑墙和射击。实机本回合筑墙并登高，后续回合使用十字弩才会俯射。',
        'phases':[[.45,'开挖'],[.55,'起尘'],[.7,'上升'],[1.15,'墙体展开'],[1.2,'驻守'],[4,'保留城墙']],
    },
    '042': {
        'costume':'spartan',
        'note':'保留实机脸部与骨架，按网页姿态点换盔、举盾和横矛。原盔和矛绑定头部及远手，金盾跟随近手。',
        'phases':[[.45,'结印'],[.8,'气焰'],[1.05,'换盔举盾'],[1.5,'持矛'],[1.95,'横矛'],[2.4,'收势'],[4,'保留强化']],
    },
    '141': {
        'costume':'martial',
        'note':'按原网页的四张静态姿势适配实机骨架，遮挡的关节按轮廓估计。金发、九帧气焰和闪光取自原素材。',
        'phases':[[.4,'蓄力'],[.55,'起焰'],[1.15,'闪光'],[1.2,'变身'],[1.75,'金发待机'],[1.85,'收焰'],[4,'保留强化']],
    },
    '031': {
        'costume': 'spartan',
        'note': '双方共用一颗陨石，按触地与冲击到达两侧的时刻对齐。实机两次受击落在同一采样帧，双方生命归零并结算平局。右臂横伸回收按网页选定片段适配，仅主动选择者施法。',
        'phases': [[.95, '入场'], [1.3, '下坠'], [1.7, '触地'], [1.85, '崩裂'], [1.95, '双方受击'],
                   [2.1, '外抛'], [2.8, '落石'], [3.7, '焦坑'], [5.3, '余烬'], [5.4, '平局结算']],
    },
    '033': {
        'costume': 'spartan',
        'note': '原网页为银白剑阵的逐回合演示。初施按原片左手前伸与下按，后续回合保留剑阵并沿用当回合动作。',
        'phases': [[.15, '起阵'], [.4, '成形'], [.7, '入阵'], [1.2, '环绕'], [1.75, '持续'], [2, '回到选招']],
    },
    '040': {
        'costume': 'spartan',
        'note': '按网页姿态点适配骨架，剑刃沿用原画，随近手定位。剑光保留侧视材质，地面光映射到实机场地。右侧按挥出与命中对齐单侧演示。',
    },
    '111': {
        'costume': 'ninja',
        'pose': 'ninja-amaterasu.html',
        'note': '护额下缘与下巴之间靠上四分之一处闪过红光，随头部转动，手在前面。第 12 帧核对目标瞳印的中心、大小、转角和地面黑影，按忍者网页 V7 对照火柱、闪白、环绕火丝和地面残焰。按原片第 5 帧抬手掩眼，第 20 帧松手落回腰侧。闪白后按相邻姿势过渡，网页特效单人施放。',
        'phases': [[.60, '闪光'], [.80, '瞳印'], [.95, '起燃'], [1.2, '包裹'], [1.65, '燃烧'], [2.65, '解除'], [3.15, '破散'], [3.45, '残焰'], [4.5, '复位前']],
    },
    '110': {
        'costume':'ninja',
        'note':'手游异角色原片对照压身与重现。实机按真实来袭调速，回来后站起为项目适配。无来袭不触发。',
    },
    '133': {
        'costume':'ninja',
        'note':'施放回合按规则反射来箭，两个分身都保留。原网页示意在 2.70 秒消去右分身。实机分身中箭另见后续回合。',
    },
    '112': {
        'costume': 'martial',
        'note': '前景操控手对应实机左手。右侧为网页默认路线，按离手和六次命中对齐。双方施放时以左侧角色为准。',
    },
    '120': {
        'costume': 'martial',
        'note': '按 BT3 原片抬臂贴太阳穴，接网页的前移、出拳与后撤时序。进退和轻拳采用 Mikel8888 原动作格，按实战距离对齐拳端。',
    },
    '122': {
        'costume': 'martial',
        'note': '按原片第 19–99 帧重做屈膝、离地、提右膝和放腿。背侧俯视转为正面骨架，遮挡处按骨架补间。1.65 秒后原片定格，实机随网页滞空至 4 秒。',
        'phases': [[.25, '戒备'], [.5, '屈膝'], [.55, '离地'], [.7, '提右膝'], [.95, '上升'], [1.25, '放腿'], [1.65, '气流消散'], [3, '滞空']],
    },
    '123': {
        'costume': 'martial',
        'note': '动作重做采用项目原包 Team Z2 悟空 AIR 2000，接回待机为项目补间。保留网页 14 层网格、尺度和辉光。两侧均在 2.40 秒发射，实机网格尾效约 4.42 秒消散，4.50 秒复位。',
        'phases': [[.15, '沉身'], [.65, '蓄力'], [2.25, '聚气'], [2.35, '前送'], [2.4, '发射'], [2.45, '接触'], [3.5, '持续'], [4.2, '收势']],
    },
    '131': {
        'costume': 'ninja',
        'note': '动画节选先露红门，止于成阵。实机从防守者一侧向外起门，依次为蓝、绿、红。侧面镜头保留双方和撞击点，退门时回到全场。双方同时施放时保持全场视角。',
        'phases': [[.1,'压身'],[.25,'按地'],[.35,'裂地'],[.5,'蓝门'],[.65,'绿门'],[.8,'红门'],[1.05,'成阵'],[1.1,'侧视'],[1.7,'退门'],[2.5,'复位']],
    },
    '132': {
        'costume': 'martial',
        'note': '同角色原格起跳、落地，网页指定天津饭片段参考合掌和松手。空中接姿为项目适配。三次压力均保留，单侧仅首压扣血，双方同放均未命中。',
    },
    '140': {
        'costume': 'martial',
        'note': '原片第 2、62、90、92 帧对照托举、前挥和下压。现有骨架举至发侧，双脚固定，收势为项目适配。1.90 秒投出。',
    },
    '142': {
        'costume': 'ninja',
        **json.loads((PROJECT/'tools/rig/action_sources.json').read_text('utf8'))['142']['fx']['clips'],
        'note': '切换「兽形包覆」看第 15–35 帧的人物透影。默认「能量汇聚」对应实机 0.55–1.80 秒，原片上、下和兽首侧都有细点向球内移动。两段为不同镜头，原片未展示暗球出射，实机转场与压缩为适配。',
    },
}


def check(condition, message):
    if not condition:
        raise ValueError(message)


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def pose_hashes(skill):
    if skill in ('132','123'):
        path='martial_kikoho_web' if skill=='132' else 'martial_kame'
        rig=PROJECT/f'assets/rigs/{path}.json'
        b=json.loads(rig.read_text('utf8'))
        source=HERE/'project-air'
        gate=json.loads((source/'review.json').read_text('utf8'))[skill]
        study=json.loads((source/'study.json').read_text('utf8'))
        data=ANIMATION/f'outputs/air-{skill}.json'
        ref=json.loads(data.read_text('utf8'))
        n=289 if skill=='132' else 269
        check(b['source_kind']=='project_air' and not b['draft'] and gate['study']==sha(source/'study.json')
              and len(gate['keys'])==len(gate['images']) and ref['clip_sha256']==sha(rig)
              and all(len(b[k])==n for k in ('orders','hands','far_hands','palms','reference_frames'))
              and len(ref['target'])==n and ref['frames']==b['reference_frames']
              and all(hashlib.sha256(base64.b64decode(ref['cels'][k]['src'].split(',')[1])).hexdigest()
                      ==study['sourceHashes'][k] for k in set(ref['frames'])),
              'Source or key pose mismatch '+skill)
        if skill=='132':
            check(b['pressure_grip']==[35<=i<=158 for i in range(n)]
                  and ref['frames'][199]=='11,0' and ref['frames'][209]=='0,0'
                  and all(b['orders'][i].index(8)<b['orders'][i].index(6)<b['orders'][i].index(11)
                          and 26<hypot(*(a-c for a,c in zip(*b['palms'][i])))<29 for i in range(35,159))
                  and len(ref['guide'])==9,
                  'Missing joined hands or landing')
            for g in ref['guide']:
                check(g['sha256']==sha(WEB/('anime-trio/kikoho/reference/'+g['name']+'.png')),
                      'Stale pressure guide')
        else:
            check(ref['frames'][144]=='2000,9' and ref['frames'][138]=='2000,8'
                  and all(p[0][1]>p[1][1] and min(x for x,y in p)>58 for p in b['palms'][144:245])
                  and all(abs((r[j]+l[j])*.5-h[j])<.001 for (r,l),h in zip(b['palms'],b['hands']) for j in (0,1)),
                  'Both palms must launch together at the original beam event')
        return {rig:sha(rig),data:sha(data),**{PROJECT/name:d for name,d in b['sources'].items()}}
    if skill=='122':
        rig=PROJECT/'assets/rigs/martial_flight_web.json'
        bank=json.loads(rig.read_text('utf8'))
        study=HERE/'flight-original/source.json'
        s=json.loads(study.read_text('utf8'))
        keys=s['observations']
        check(bank.get('source_kind')=='original_reference' and not bank['review']['draft']
              and s['key_pose_gate']['status']=='passed'
              and len(s['key_pose_gate']['evidence'])==len(keys)
              and bank['provenance'][study.relative_to(PROJECT).as_posix()]==sha(study)
              and all(len(bank[k])==241 for k in ('hands','far_hands','orders','source_cels','reference_frames','folded_frames'))
              and len(s['files'])==81 and all(bank['reference_frames'][k['tick']]==k['frame'] for k in keys)
              and bank['reference_frames'][99:]==[99]*142
              and bank['folded_frames']==[False]*33+[True]*208
              and all(o.index(7)<o.index(8)<o.index(10)<o.index(9) for o in bank['orders'][14:])
              and all(bank['hands'][i]!=bank['far_hands'][i] for i in range(241)),
              '122 requires reviewed flight motion and distinct ordered arms')
        data=ANIMATION/'outputs/flight-motion-reference.json'
        ref=json.loads(data.read_text('utf8'))
        check(ref['clip_sha256']==sha(rig) and ref['frames']==bank['reference_frames']
              and ref['observations']==keys and len(ref['images'])==81
              and all(hashlib.sha256(base64.b64decode(ref['images'][str(i)])).hexdigest()==
                      s['files'][f'tools/animation/vfx-web/outputs/remaining/flight-reference/zero-{i:03}.webp']
                      for i in range(19,100)), 'Refresh flight reference export')
        peak=ref['target'][57]
        check(peak['arms']['left'][2][1]<peak['arms']['left'][0][1]
              and peak['arms']['right'][2][1]>peak['arms']['right'][0][1]
              and peak['legs']['right'][1][1]<peak['legs']['left'][1][1]
              and all(p['arms']['left'][2]==bank['hands'][i] and p['arms']['right'][2]==bank['far_hands'][i]
                      for i,p in enumerate(ref['target'])), 'Flight must lift the left arm and right knee')
        return {rig:sha(rig),data:sha(data),**{PROJECT/k:v for k,v in
                (bank['provenance']|s['files']).items()}}
    if skill == '120':
        rig = PROJECT/'assets/rigs/martial_solar_web.json'
        bank = json.loads(rig.read_text('utf8'))
        study = PROJECT/'tools/rig/solar_study.json'
        observed = json.loads(study.read_text('utf8'))
        provenance = bank['provenance']
        check(bank['source_kind']=='original_reference' and not bank['review']['draft']
              and all(len(bank[k])==241 for k in ('hands','far_hands','orders','source_cels','reference_frames'))
              and not any(c.startswith('anime-') for c in bank['source_cels'])
              and [k['frame'] for k in observed['observations']]==[4,8,11,12,18]
              and provenance['study_sha256']==sha(study)
              and provenance['sources']==observed['source_files']
              and len(provenance['sources'])==43, 'Solar motion is missing its reviewed original observations')
        contacts=bank.get('temple_contacts',[])
        check(len(contacts)==2 and all(len(t['active'])==241 and len(t['faces'])==21 for t in contacts)
              and all(o.index(9)>o.index(6) and o.index(9)>o.index(11) for o in bank['orders'])
              and bank['orders'][96]==bank['orders'][97], 'Solar whole-arm occlusion or contact/recovery regression')
        paths = {'assets/rigs/martial/rig.json':provenance['rig_sha256'],
                 'assets/rigs/martial_idle.json':provenance['idle_sha256'], **provenance['sources'],
                 **observed['project_adaptation']['temple_calibration']['assets'],
                 **observed['project_adaptation']['key_pose_gate']['evidence'],
                 **{'tools/animation/work/spartan-28/solar-head-study/'+n:h for n,h in
                    observed['project_adaptation']['temple_calibration']['evidence'].items()}}
        check(all(sha(PROJECT/p)==h for p,h in paths.items()), 'Solar motion reference or approved body changed')
        baker = PROJECT/'tools/rig/bake_solar_motion.py'
        reference = PROJECT/'tools/animation/outputs/solar-motion-reference.json'
        exported = json.loads(reference.read_text('utf8'))
        check(exported['clip_sha256']==sha(rig) and exported['study_sha256']==sha(study)
              and len(exported['target'])==241,'Solar reference preview differs from the actual motion')
        tail=reference.with_name('solar-motion-tail.json')
        adopted=exported['original_webp']
        frames=adopted+json.loads(tail.read_text('utf8'))
        check(len(adopted)==exported['last_adopted_source_frame']+1==24 and len(frames)==43,
              'Solar reference must defer only the 19 unused frames')
        for i,encoded in enumerate(frames):
            path=f'tools/animation/vfx-web/outputs/remaining/solar-reference/bt3-{i:03}.webp'
            check(hashlib.sha256(base64.b64decode(encoded,validate=True)).hexdigest()==observed['source_files'][path],
                  f'Packed solar reference changed: {path}')
        page=reference.with_suffix('.html')
        return {rig:sha(rig),study:sha(study),baker:sha(baker),reference:sha(reference),page:sha(page),tail:sha(tail),
                **{PROJECT/p:h for p,h in paths.items()}}
    if skill in TRACED_HOLDS:
        stem,_,n,pose=TRACED_HOLDS[skill]
        rig=PROJECT/f'assets/rigs/martial_{stem}_web.json'
        bank=json.loads(rig.read_text('utf8'))
        check(all(len(bank[k])==n for k in ('hands','far_hands','orders','source_cels'))
              and pose in bank['source_cels'] and bank['frames'],f'Incomplete static holds: {skill}')
        source=PROJECT/'assets/presentation/fx/anime-static/source.json'
        art=json.loads(source.read_text('utf8'))
        check(len(art['trace'][pose[6:]]['points'])==11, f'Missing original landmarks: {skill}')
        return {rig:sha(rig),source:sha(source),
                **{PROJECT/name:digest for name,digest in (art['sources']|art['sourceCode']).items()}}
    if skill not in POSE_BANKS:
        return {}
    pose = WEB_SKILLS[skill]['pose']
    path, _, count = POSE_BANKS[skill]
    rig = PROJECT/path
    check(pose['kind'] == 'skeleton' and rig.is_file(), f'Missing exported pose bank: {skill}')
    bank = json.loads(rig.read_text('utf8'))
    check(bank['rate'] == 60 and len(bank['orders']) == count and bank['frames']
          and abs(bank['seconds']-(count-1)/60)<.00001, f'Unexpected pose bank: {skill}')
    digests = bank.get('sources', {})
    check(pose['files'] and set(pose['files']).issubset(digests), f'Incomplete pose source hashes: {skill}')
    for name, digest in digests.items():
        check(sha(PROJECT/name) == digest, f'Pose source changed: {name}')
    return {rig: sha(rig), **{PROJECT/name: digest for name, digest in digests.items()}}


def check_costume_charge(bank, outfit):
    import struct
    raw = base64.b64decode(bank['frames'], validate=True)
    stride = len(raw)//187
    def bone(t, n):
        return struct.unpack_from('<6f', raw, t*stride+n*24)
    if outfit=='ninja':
        for t in range(132,153):
            x,y = bank['hands'][t]
            check(x > bone(t,19)[4] and y >= bank['hands'][t-1][1]-.15,
                  f'Ninja charge wrist folds back on release at {t}')
        return
    faces = bank['shield_inner']
    check(not faces[0] and faces[40] and not faces[-1], 'Missing charge shield handoff')
    for t in range(1,187):
        prev,now = bone(t-1,143),bone(t,143)
        if faces[t]!=faces[t-1]:
            check(min(abs(prev[0]),abs(now[0]))<.2, f'Shield flipped face-on at {t}')
        check(hypot(prev[4]-now[4],prev[5]-now[5])<20, f'Shield jumped between sockets at {t}')


def required_reference(clip, root=WEB):
    path=root/clip['file']
    check(path.is_file() and sha(path)==clip['sha256'], f'指定参考缺失或版本不符，阻塞验收 {path}')
    return path


def source_hashes(skill):
    entry = WEB / WEB_SKILLS[skill]['entry'].split('?')[0]
    if skill=='111':
        entry=ANIMATION/'outputs'/SKILLS[skill]['pose']
        subprocess.run([sys.executable,str(PROJECT/'tools/rig/bake_amaterasu.py'),'--check'],check=True)
    sources = {entry: sha(entry)}
    for key in ('reference_clip','form_clip'):
        if clip:=SKILLS[skill].get(key):
            sources[required_reference(clip)]=clip['sha256']
    if skill == '000':
        src = SWORD_WEB/'source.json'
        fx = json.loads(src.read_text('utf8'))
        poses = json.loads((WEB/'remaining/art/poses.json').read_text('utf8'))['posePoints']
        cels = fx['sourceCels']
        changes = [(i,cel) for i,cel in enumerate(cels) if not i or cel!=cels[i-1]]
        check(fx['id']==skill and fx['duration']==4 and fx['contact']==1.34 and len(cels)==241
              and changes==[(i,'sword-'+cel) for i,cel in zip(
                  (0,28,39,43,48,52,56,60,65,66,79,101,103,108,112,116,120,125,129,131),
                  ['idle','ready']+['run-a','run-b']*3+['run-a','ready','strike']+['run-a','run-b']*4+['idle'])]
              and fx['posePoints']=={name:poses[name] for name in set(cels)}, 'Incorrect common sword poses or timing')
        for outfit in ('spartan','ninja'):
            path = PROJECT/f'assets/rigs/{outfit}_common_sword.json'
            bank = json.loads(path.read_text('utf8'))
            check(bank['seconds']==4 and bank['source_cels']==cels and bank['frames']
                  and all(len(bank[k])==241 for k in ('hands','far_hands','orders')), f'Wrong 000 pose bank: {outfit}')
            sources[path] = sha(path)
        sources[src] = sha(src)
        sources.update({PROJECT/name:digest for name,digest in fx['sources'].items()})
        for name in set(cels)|{'fx-slash','fx-hit','fx-ward'}:
            web = WEB/'remaining'/('warrior-refs' if name.startswith('fx-') else 'art')/(name+'.webp')
            sources[SWORD_WEB/web.name] = sources[web]
        for name in ('moves.js','player.js'):
            path = WEB/'remaining'/name
            sources[path] = sha(path)
    elif skill == '001':
        path=JUMP_WEB/'source.json'
        fx=json.loads(path.read_text('utf8'))
        poses=json.loads((WEB/'remaining/art/poses.json').read_text('utf8'))['posePoints']
        ticks=[i/60 for i in range(241)]
        u=[min(1,max(0,(t-.78)/1.06)) for t in ticks]
        heights=[112*4*p*(1-p) for p in u]
        holds=[('jump' if h/112>.08 else 'dodge') if .64<t<2 else 'idle' for h,t in zip(heights,ticks)]
        check(fx['id']=='001' and fx['rate']==60 and fx['duration']==4 and fx['heights']==heights
              and fx['sourceCels']==holds and fx['posePoints']=={name:poses[name] for name in set(holds)}
              and fx['dust']==[dict(start=.78,duration=.3,width=90),dict(start=1.84,duration=.45,width=132)],
              'Wrong jump trajectory, dust or poses')
        sources[path]=sha(path)
        sources.update({PROJECT/name:digest for name,digest in fx['sources'].items()})
        sources[JUMP_WEB/'fx-dust.webp']=sources[WEB/'remaining/warrior-refs/fx-dust.webp']
        for outfit in ('spartan','ninja'):
            path=PROJECT/f'assets/rigs/{outfit}_common_jump.json'
            bank=json.loads(path.read_text('utf8'))
            check(bank['source_cels']==holds and len(bank['orders'])==241 and bank['frames'], 'Incorrect jump bank')
            sources[path]=sha(path)
    elif skill == '002':
        path = GUARD_WEB/'source.json'
        fx = json.loads(path.read_text('utf8'))
        poses = json.loads((WEB/'remaining/art/poses.json').read_text('utf8'))['posePoints']
        check(fx['id']=='002' and fx['duration']==4
              and fx['shield']==dict(center=[31,-51],width=55,start=.55,end=2.4)
              and fx['posePoints']=={name:poses[name] for name in ('idle','guard')}, 'Incorrect common shield geometry')
        sources[path] = sha(path)
        sources.update({PROJECT/name:digest for name,digest in fx['sources'].items()})
        for outfit in ('spartan','ninja'):
            path = PROJECT/f'assets/rigs/{outfit}_common_guard.json'
            bank = json.loads(path.read_text('utf8'))
            check(bank['seconds']==4 and bank['source_cels']==['idle']*38+['guard']*101+['idle']*102
                  and bank['frames'] and len(bank['hands'])==241, f'Wrong 002 held guard: {outfit}')
            sources[path] = sha(path)
        for web,asset in [('art/shield.webp','potion/shield.webp'),('warrior-refs/fx-hit.webp','shield-melee-web/fx-hit.webp')]:
            sources[WEB/'remaining'/web] = sources[PROJECT/'assets/presentation/fx'/asset]
        for name in ('moves.js','player.js','warrior-refs/bolt.webp','art/crossbow.webp','art/crossbow-empty.webp'):
            path = WEB/'remaining'/name
            sources[path] = sha(path)
    elif skill == '003':
        from PIL import Image
        fx = json.loads((CHARGE_WEB/'source.json').read_text('utf8'))
        html, _, query = fx['source'].partition('?')
        poses = json.loads((WEB/'remaining/art/poses.json').read_text('utf8'))['posePoints']
        check(fx['id']==skill and (PROJECT/html).resolve()==entry and query=='id=003&chargeStyle=volume'
              and fx['rate']==60 and len(fx['frames'])==187
              and fx['posePoints']=={name:poses[name] for name in ('idle','seal')}
              and fx['events']==dict(ready=.4,ignite=2/3,sweep=.4+10/30,crest=.4+14/30,
                                     hold=.4+25/30,cut=.4+52/30,clear=2.4), 'Incorrect volume study or timing')
        with Image.open(CHARGE_WEB/'field.png') as field:
            check(field.mode=='L' and field.size==(256,256)
                  and field.tobytes()==(CHARGE_WEB/'buffers.bin').read_bytes(), 'Charge field differs from WebGL R8 source')
        for i, frame in enumerate(fx['frames']):
            age = i/60-fx['events']['ignite']
            passes = [(0,80,age>.08),(5,58,True),(1,5,age<.64),(2,28,.054<age<1.44),(3,18,age<.112)]
            expected = [(front,layer,n) for front in (False,True) for layer,n,shown in passes
                        if shown and 0<=age<=fx['events']['cut']-fx['events']['ignite']+.26]
            draws = frame['draws']
            check(frame['time']==i/60 and all(not d['uniforms']['study'] and d['depthTest'] is False
                  and d['blend']==['ONE','ONE_MINUS_SRC_ALPHA'] for d in draws)
                  and [(d['uniforms']['front'],d['uniforms']['layer'],d['instances']) for d in draws]==expected,
                  f'Wrong web charge foreground/background at {i}')
        cels = ['seal' if .55<i/60<2.2 else 'idle' for i in range(187)]
        for outfit in ('spartan','ninja'):
            path = PROJECT/f'assets/rigs/{outfit}_charge_web.json'
            bank = json.loads(path.read_text('utf8'))
            check(bank['seconds']==3.1 and bank['source_cels']==cels and bank['frames']
                  and all(len(bank[k])==187 for k in ('hands','far_hands','orders')), f'Wrong 003 pose bank: {outfit}')
            sources[path] = sha(path)
            dossier = PROJECT/'tools/animation/work/spartan-28/costume-charge'
            review = dossier/'review.json'
            check(bank.get('draft') is False and bank['source'].startswith('https://www.youtube.com/')
                  and len(set(map(tuple,bank['hands'])))>10, f'Static or draft 003 bank: {outfit}')
            check_costume_charge(bank, outfit)
            sources[review] = sha(review)
            for filename, digest in bank['sources'].items():
                check(sha(PROJECT/filename)==digest, f'Changed 003 source: {filename}')
                sources[PROJECT/filename] = digest
            original = json.loads((dossier/outfit/'source.json').read_text('utf8'))
            check(len(original['samples'])==(25 if outfit=='spartan' else 29)
                  and bank['source']==original['url'], f'Wrong charge reference for {outfit}')
            for i,(_,digest) in enumerate(original['samples']):
                sample = dossier/outfit/f'{i:02}.png'
                check(sha(sample)==digest, f'Changed charge reference: {sample}')
                sources[sample] = digest
        # The runtime bank freezes the original web export. A separate browser
        # recording binds a revised host player to all of the same 187 samples.
        player = 'tools/animation/vfx-web/outputs/remaining/player.js'
        web_sources = dict(fx['sources'])
        if sha(PROJECT/player) != web_sources[player]:
            receipt = dossier/'player-review.json'
            probe = dossier/'verify-player.cjs'
            rec = json.loads(receipt.read_text('utf8'))
            check(rec['player']==player and rec['previous']==web_sources[player]
                  and rec['probe']==sha(probe) and rec['events']==fx['events']
                  and rec['calls']==[[i/60,270,330,680,cels[i]+'.webp','idle.webp'] for i in range(187)],
                  'Shared player changed without a verified 003 timeline')
            sources[receipt], sources[probe] = sha(receipt), sha(probe)
            web_sources[player] = rec['current']
        sources.update({PROJECT/name:digest for name,digest in web_sources.items()})
        study=PROJECT/'tools/animation/work/spartan-28/power-charge-original/source.json'
        original=json.loads(study.read_text('utf8'))
        check(original['key_pose_gate']['status']=='passed','Charge key poses not approved')
        for item in original['original_sprites']:
            path=study.parent/item['file']
            check(sha(path)==item['sha256'],f'Changed original charge sprite: {path}')
            sources[path]=sha(path)
        for suffix,gain,release,total in [('_web',40,132,187),('',16,40,64)]:
            path=PROJECT/f'assets/rigs/martial_charge{suffix}.json'
            bank=json.loads(path.read_text('utf8'))
            keys=bank['reference_frames']
            check(not bank['review']['draft'] and bank['provenance']['study_sha256']==sha(study)
                  and len(keys)==len(bank['orders'])==total and bank['effect_reference_cel']=='seal'
                  and keys[gain-10:gain]==[2]*2+[0]*3+[1]*5
                  and keys[gain:release]==[3+(i//5)%2 for i in range(release-gain)]
                  and keys[release:release+12]==[3]*2+[4]*10, 'Wrong martial charge source or clock')
            sources[path]=sha(path)
        for name in ('source.json','buffers.bin','field.png','shaders.json'):
            sources[CHARGE_WEB/name] = sha(CHARGE_WEB/name)
    elif skill == '010':
        fx = json.loads((POTION/'source.json').read_text('utf8'))
        poses = json.loads((WEB/'remaining/art/poses.json').read_text('utf8'))['posePoints']
        cels = fx['sourceCels']
        changes = [(i, cel) for i, cel in enumerate(cels) if not i or cel != cels[i-1]]
        check(fx['id']=='010' and fx['duration']==4 and fx['rate']==60 and fx['gain']==1.16
              and len(cels)==241 and changes==[(0, 'idle'), (26, 'guard'), (36, 'potion-ready'),
              (48, 'potion-lift'), (58, 'potion-sip'), (75, 'potion-sip-low'), (92, 'potion-lift-empty'),
              (101, 'potion-ready-empty'), (113, 'potion-stow'), (124, 'guard')]
              and fx['posePoints']=={cel: poses[cel] for cel in set(cels)}
              and fx['ward']=={'count':34,'columns':8,'rows':5,'origin':[40,64],'cell':[148,104]},
              'Incorrect potion pose, ward or timing')
        for outfit in ('spartan', 'ninja'):
            path = PROJECT/f'assets/rigs/{outfit}_potion.json'
            bank = json.loads(path.read_text('utf8'))
            check(bank['seconds']==4 and bank['source_cels']==cels and bank['frames']
                  and all(len(bank[key])==241 for key in ('hands','far_hands','mouths','orders')),
                  f'Incorrect potion pose bank: {outfit}')
            sources[path] = sha(path)
        sources.update({PROJECT/name: digest for name, digest in fx['sources'].items()})
        for image in POTION_IMAGES:
            sources[POTION/image] = sources[WEB/'remaining/art'/image]
        sources[POTION/'ward.webp'] = sources[WEB/'remaining/warrior-refs/fx-ward.webp']
        for path in [POTION/'source.json', WEB/'remaining/player.js']:
            sources[path] = sha(path)
    elif skill == '011':
        fx = json.loads((DIG/'source.json').read_text('utf8'))
        points = json.loads((WEB/'remaining/art/poses.json').read_text('utf8'))['posePoints']
        check(fx['id']=='011' and fx['duration']==4 and fx['rate']==60
              and fx['posePoints']=={k:points[k] for k in ('idle','dig','dig-recover')}
              and fx['dust']=={'count':25,'columns':8,'rows':4,'cell':[176,80],'origin':[88,60]},
              'Unexpected dig source')
        for outfit in ('spartan','ninja'):
            path = PROJECT/f'assets/rigs/{outfit}_dig.json'
            bank = json.loads(path.read_text('utf8'))
            check(bank['seconds']==4 and bank['frames'] and len(bank['orders'])==len(bank['hands'])==len(bank['far_hands'])==241
                  and bank['source_cels']==['idle']*19+['dig']*83+['dig-recover']*47+['idle']*92,
                  f'Incorrect digging pose bank: {outfit}')
            sources[path] = sha(path)
        for name,digest in fx['sources'].items():
            path = PROJECT/name
            sources[path] = digest
            if path.suffix=='.webp':
                sources[DIG/path.name] = digest
        for path in [DIG/'source.json', WEB/'remaining/moves.js', WEB/'remaining/player.js']:
            sources[path] = sha(path)
    elif skill=='141':
        src = json.loads((SAIYAN/'source.json').read_text('utf8'))
        trace = src['trace']
        points = trace['points']
        poses = ('idle','charge','gold-charge','gold-idle')
        # The normal charge frame shows two separate fists above one another.
        far_x,far_y = points['charge'][4]
        near_x,near_y = points['charge'][6]
        check(src['id']=='141' and src['duration']==4 and src['goldTime']==1.19
              and trace['canvas']==[720,720] and trace['actorAnchor']==[360,718]
              and all(len(points[k])==11 for k in poses)
              and 270<=far_x<=329 and 472<=far_y<=520 and 278<=near_x<=340 and 505<=near_y<=552
              and far_y<near_y, 'Wrong Saiyan pose origin or switched charge fists')
        bank = PROJECT/'assets/rigs/martial_saiyan.json'
        rig = json.loads(bank.read_text('utf8'))
        cels = rig['source_cels']
        check(rig['seconds']==4 and len(cels)==len(rig['orders'])==len(rig['hands'])==len(rig['far_hands'])==241
              and [(i,v) for i,v in enumerate(cels) if not i or cels[i-1]!=v]==
              list(zip((0,22,72,103),('saiyan-'+v for v in poses))), 'Missing one of the four held Saiyan poses')
        sources.update({PROJECT/k:v for k,v in src['sources'].items()})
        # The original 141 export used the work player. The published copy
        # adds reference-pane guards for 040 and 122 only. Pin both independently.
        player=WEB/'remaining/player.js'
        sources[WEB.parent/'work/remaining/player.js']=sources[player]
        sources[player]='e71a68dd224f994f3b02926e8acfd588785d0e4f3f7663333225eb6db3da2254'
        for pose,attachment in src['images'].items():
            check(attachment['head']==points['gold-'+pose][0]
                  and sources[PROJECT/attachment['source']]==attachment['sha256'], 'Wrong golden hair anchor')
        for path in (bank,SAIYAN/'source.json',SAIYAN/'hair-idle.png',SAIYAN/'hair-charge.png',WEB/'remaining/moves.js'):
            sources[path] = sha(path)
        sources[SAIYAN/'aura.png'] = sources[WEB/'remaining/anime-refs/141-strip.png']
        sources[SAIYAN/'hit.webp'] = sources[WEB/'remaining/warrior-refs/fx-hit.webp']
    elif skill=='042':
        src = json.loads((POWER/'source.json').read_text('utf8'))
        poses = WEB/'remaining/art/poses.json'
        points = json.loads(poses.read_text('utf8'))['posePoints']
        cels = src['sourceCels']
        check(src['id']=='042' and src['duration']==4 and len(cels)==241
              and [(i,v) for i,v in enumerate(cels) if i==0 or v!=cels[i-1]]==[
                  (0,'idle'),(26,'seal'),(63,'awakened-ward'),(90,'awakened-idle'),
                  (115,'awakened-strike'),(144,'awakened-idle')]
              and all(points[k]==src['posePoints'][k] for k in set(cels))
              and all(src['images'][k]['farHand']==points[k][4] for k in POWER_SPEARS),
              'Incorrect Spartan source poses or far hand')
        sources[PROJECT/src['source']] = src['sha256']
        for costume in ('spartan','ninja'):
            path = PROJECT/f'assets/rigs/{costume}_spartan_power.json'
            rig = json.loads(path.read_text('utf8'))
            attach = src['headAttach'][costume]
            check(attach['sourceFaceWidth']==50 and attach['left'][0]<attach['local'][0]<attach['right'][0]
                  and rig['seconds']==4 and rig['source_cels']==cels
                  and len(rig['hands'])==len(rig['far_hands'])==len(rig['orders'])==241,
                  f'Wrong helmet or weapon attachments: {costume}')
            sources[path] = sha(path)
        for path in (poses, WEB/'remaining/warrior.js', WEB/'remaining/player.js', WEB/'remaining/moves.js',
                     POWER/'source.json', POWER/'helmet.png', *(POWER/(k+'-spear.png') for k in POWER_SPEARS)):
            sources[path] = sha(path)
        for source,asset in ((WEB/'remaining/warrior-refs/fx-aura.webp',POWER/'fx-aura.webp'),
                             (WEB/'remaining/art/shield.webp',POTION/'shield.webp')):
            sources[source] = sources[asset] = sha(source)
    elif skill=='030':
        src = json.loads(WALL.read_text('utf8'))
        check(src['id']=='030' and src['shieldCount']==3 and src['shieldWidth']==76
              and src['sourceEvents']['release']==.94 and .94<src['sourceEvents']['contact']<1.2,
              'Unexpected shield wall reference')
        sources.update({PROJECT/k:v for k,v in source_hashes('013').items()})
        sources.update({PROJECT/k:v for k,v in src['sources'].items()})
        sources[WEB/'remaining/warrior-refs/fx-dust.webp'] = sources[SHIELD_MELEE/'fx-dust.webp']
        sources[WALL] = sha(WALL)
    elif skill=='032':
        src = json.loads((TRAP/'source.json').read_text('utf8'))
        cels = ['idle']*19+['seal']*29+['dig-recover']*101+['idle']*92
        points = json.loads((WEB/'remaining/art/poses.json').read_text('utf8'))['posePoints']
        check(src['id']=='032' and src['duration']==4 and src['sourceCels']==cels
              and (src['trapX'],src['hingeX'],src['width'])==(84,-56,112)
              and all(points[k]==src['posePoints'][k] for k in set(cels)), 'Wrong trap art or rig')
        sources.update({PROJECT/k:v for k,v in source_hashes('021').items()})
        for path,digest in src['sources'].items():
            sources[PROJECT/path] = digest
            if path.endswith('.webp'):
                sources[TRAP/Path(path).name] = digest
        for outfit in ('spartan','ninja'):
            path = PROJECT/f'assets/rigs/{outfit}_trap.json'
            bank = json.loads(path.read_text('utf8'))
            check(bank['seconds']==4 and bank['source_cels']==cels and len(bank['orders'])==241,
                  f'Incorrect trap bank: {outfit}')
            sources[path] = sha(path)
        sources[TRAP/'source.json'] = sha(TRAP/'source.json')
    elif skill=='022':
        src = json.loads((LIFESTEAL/'source.json').read_text('utf8'))
        points = json.loads((WEB/'remaining/art/poses.json').read_text('utf8'))['posePoints']
        reference = json.loads((SHIELD_MELEE/'source.json').read_text('utf8'))
        cels = ['strike' if pose=='shield-impact' else pose for pose in reference['sourceCels']]
        check(src['id']=='022' and src['duration']==4 and src['sourceCels']==cels
              and all(points[k]==v for k,v in src['posePoints'].items()), 'Wrong lifesteal source poses')
        for outfit in ('spartan','ninja'):
            path = PROJECT/f'assets/rigs/{outfit}_lifesteal.json'
            bank = json.loads(path.read_text('utf8'))
            check(bank['seconds']==4 and bank['source_cels']==cels and bank['frames']
                  and len(bank['orders'])==len(bank['hands'])==len(bank['far_hands'])==241,
                  f'Incorrect lifesteal bank: {outfit}')
            sources[path] = sha(path)
        sources.update({PROJECT/k:v for k,v in source_hashes('021').items()})
        for name,digest in src['sources'].items():
            path = PROJECT/name
            sources[path] = digest
            if path.suffix=='.webp':
                sources[LIFESTEAL/path.name] = digest
        feedback = json.loads(SPIKES.read_text('utf8'))['feedback']
        check(feedback['heart']==dict(size=7,startAfterContact=.07,spacing=.15,duration=.83,count=3),
              'Wrong lifesteal heart timing')
        sources[SPIKES.parent/'heart.png'] = feedback['files']['heart.png']
        sources[SPIKES] = sha(SPIKES)
        sources[LIFESTEAL/'source.json'] = sha(LIFESTEAL/'source.json')
    elif skill in ('021','023'):
        fx = json.loads((SHIELD_MELEE/'source.json').read_text('utf8'))
        points = json.loads((WEB/'remaining/art/poses.json').read_text('utf8'))['posePoints']
        check(skill in fx['ids'] and fx['duration']==4 and fx['rate']==60 and fx['contact']==1.54
              and fx['charge']==[.42,.63] and fx['dust']==[1,.57] and fx['slash']==[1.51,.32]
              and fx['impact']==[1.54,.46] and all(points[k]==v for k,v in fx['posePoints'].items()),
              'Shield melee source or timing mismatch')
        cels = fx['sourceCels']
        check([(i,k) for i,k in enumerate(cels) if i==0 or cels[i-1]!=k]==[
              (0,'idle'),(19,'windup'),(60,'run-b'),(65,'run-a'),(70,'run-b'),(75,'run-a'),
              (80,'run-b'),(85,'run-a'),(88,'shield-impact'),(129,'run-a'),(130,'run-b'),
              (135,'run-a'),(140,'run-b'),(145,'run-a'),(149,'idle')], 'Incorrect rush pose sequence')
        for outfit in ('spartan','ninja'):
            path = PROJECT/f'assets/rigs/{outfit}_shield_melee.json'
            bank = json.loads(path.read_text('utf8'))
            check(bank['seconds']==4 and bank['source_cels']==cels and bank['frames']
                  and len(bank['orders'])==len(bank['hands'])==len(bank['far_hands'])==241,
                  f'Incorrect shield melee pose bank: {outfit}')
            sources[path] = sha(path)
        for name,digest in fx['sources'].items():
            path = PROJECT/name
            sources[path] = digest
            if path.suffix=='.webp':
                if path.name=='shield.webp':
                    sources[POTION/path.name] = digest
                elif path.name!='fx-ward.webp':
                    sources[SHIELD_MELEE/path.name] = digest
        ward = WEB/'remaining/warrior-refs/fx-ward.webp'
        sources[POTION/'ward.webp'] = sources[ward] = sha(ward)
        outline = PROJECT/'assets/presentation/props/shield-outline.json'
        edge = json.loads(outline.read_text('utf8'))
        check(edge['source']=='assets/presentation/props/shield.png'
              and len(edge['rows'])==edge['size'][1] and edge['alphaCutoff']==0
              and all(0<=left<right<=edge['size'][0] for left,right in edge['rows']),
              'Invalid persistent shield outline')
        sources[outline] = sha(outline)
        sources[PROJECT/edge['source']] = edge['sha256']
        for path in [SHIELD_MELEE/'source.json', WEB/'remaining/moves.js', WEB/'remaining/player.js']:
            sources[path] = sha(path)
    elif skill in ('013','020'):
        fx = json.loads((GUARD/'source.json').read_text('utf8'))
        points = json.loads((WEB/'remaining/art/poses.json').read_text('utf8'))['posePoints']
        check(fx['id']=='013' and fx['duration']==4 and fx['rate']==60
              and fx['shieldCenter']==[34,-53] and fx['shieldWidth']==56
              and fx['posePoints']=={k:points[k] for k in ('idle','guard')}, 'Unexpected guard source')
        for outfit in ('spartan','ninja'):
            path = PROJECT/f'assets/rigs/{outfit}_guard.json'
            bank = json.loads(path.read_text('utf8'))
            check(bank['seconds']==4 and bank['source_cels']==['idle']*26+['guard']*215
                  and bank['frames'] and len(bank['orders'])==len(bank['hands'])==len(bank['far_hands'])==241,
                  f'Incorrect guard pose bank: {outfit}')
            sources[path] = sha(path)
        if skill=='013':
            sources.update({PROJECT/name:digest for name,digest in source_hashes('012').items()})
        else:
            spikes = json.loads(SPIKES.read_text('utf8'))
            feedback = spikes['feedback']
            check(spikes['id']=='020' and spikes['duration']==4
                  and spikes['poseReferences']==['assets/rigs/spartan_guard.json','assets/rigs/ninja_guard.json']
                  and spikes['spikes']==dict(count=3,width=56,rowStep=.23,fill='#c1e5e8',outline='#39495a',stroke=1.8)
                  and feedback['contact']==dict(parry=[100,.18],hit=[100,.26,.04,1,2],localFade=.075)
                  and feedback['pivot']==[32,32] and feedback['cell']==64
                  and all(sha(PROJECT/k)==v for k,v in spikes['sources'].items()),
                  'Wrong spiked shield geometry or reference')
            for filename in ('ray.png','glow.png'):
                sources[SPIKES.parent/filename] = feedback['files'][filename]
            sources.update({PROJECT/k:v for k,v in source_hashes('021').items()})
            for path in [SPIKES, WEB/'remaining/moves.js', WEB/'remaining/player.js']:
                sources[path] = sha(path)
        sources.update({PROJECT/name:digest for name,digest in fx['sources'].items()})
        sources[WEB/'remaining/art/shield.webp'] = sources[POTION/'shield.webp']
        sources[WEB/'remaining/warrior-refs/fx-ward.webp'] = sources[POTION/'ward.webp']
        sources[GUARD/'source.json'] = sha(GUARD/'source.json')
    elif skill in ('012', '041'):
        fx = json.loads((BOW/'source.json').read_text('utf8'))
        points = json.loads((WEB/'remaining/art/poses.json').read_text('utf8'))['posePoints']
        check(fx['ids']==['012','041'] and fx['rate']==60 and fx['duration']==4
              and (fx['release'],fx['speed'],fx['wallRelease'],fx['wallSpeed'])==(1.2,1800,1.88,1900)
              and all(points[cel]==pose for cel,pose in fx['posePoints'].items()),
              'Unexpected crossbow source or timing')
        wall = skill=='041'
        atlas = fx['contactAtlas']
        check((atlas['cell'], atlas['columns'], atlas['frames'], atlas['rate'], atlas['origin'])==
              (256,6,18,60,[128,128]) and set(atlas['files'])=={'block.png','hit.png','wall-block.png','wall-hit.png','reflect-parry.png'},
              'Unexpected crossbow impact atlas')
        for name,digest in atlas['files'].items():
            sources[BOW/name] = digest
        check(fx['bolt']['cell']==256 and fx['bolt']['origin']==[128,128], 'Unexpected bolt origin')
        sources[BOW/'bolt.png'] = fx['bolt']['sha256']
        sources[BOW/'bolt-bare.png'] = fx['bolt']['bareSha256']
        changes = ([(0,'idle'), (19,'crossbow-down'), (113,'crossbow-down-empty'), (168,'idle')]
                   if wall else [(0,'idle'), (19,'crossbow-load'), (63,'crossbow'), (72,'crossbow-empty'), (149,'idle')])
        if wall:
            build = json.loads(PALISADE.read_text('utf8'))
            check(build['id']=='041' and build['duration']==4 and build['rise']==[.67,1.2]
                  and build['build']==dict(start=.42,end=1.15,width=146,centerX=41)
                  and build['upgradedBow']==dict(id='012',release=1.88,speed=1900),'Wrong wall study')
            sources.update({PROJECT/k:v for k,v in build['sources'].items()})
            sources[PALISADE] = sha(PALISADE)
        for outfit in ('spartan', 'ninja'):
            if wall:
                path = PROJECT/f'assets/rigs/{outfit}_wall_build.json'
                bank = json.loads(path.read_text('utf8'))
                check(bank['seconds']==4 and len(bank['orders'])==241
                      and bank['source_cels']==['idle']*26+['dig']*43+['crossbow-down']*3+['idle']*169,
                      f'Incorrect wall construction pose: {outfit}')
                sources[path] = sha(path)
            path = PROJECT/f'assets/rigs/{outfit}_{"wallbow" if wall else "crossbow"}.json'
            bank = json.loads(path.read_text('utf8'))
            cels = bank['source_cels']
            check(bank['seconds']==4 and bank['frames'] and set(cels)<=fx['posePoints'].keys()
                  and all(len(bank[key])==241 for key in ('source_cels','orders','hands','far_hands','muzzles'))
                  and [(i,c) for i,c in enumerate(cels) if not i or c!=cels[i-1]]==changes,
                  f'Incorrect {skill} pose bank: {outfit}')
            sources[path] = sha(path)
        for name, digest in fx['sources'].items():
            path = PROJECT/name
            sources[path] = digest
            if path.suffix=='.webp':
                sources[BOW/path.name] = digest
        for path in [BOW/'source.json', WEB/'remaining/moves.js', WEB/'remaining/player.js']:
            sources[path] = sha(path)
    elif skill == '031':
        fx = json.loads((METEOR/'source.json').read_text('utf8'))
        native = json.loads((METEOR/'native.json').read_text('utf8'))
        check(fx['source'] == (WEB.relative_to(PROJECT)/WEB_SKILLS[skill]['entry']).as_posix()
              and fx['contact'] == 1.7 and fx['duration'] == 5.4 and fx['rate'] == 60 and len(fx['frames']) == 325
              and fx['fracture']['pieces'] == 90 and fx['fracture']['vertices'] == 18360
              and all(fx[key] == native[key] for key in ('source', 'sources', 'contact', 'arrivals', 'fracture', 'blocks'))
              and len(native['materials']) == len(json.loads((METEOR/'shaders.json').read_text('utf8'))) == 6,
              'Unexpected Meteor source')
        for name, digest in fx['sources'].items():
            sources[PROJECT/name] = digest
        for path in [METEOR/'source.json', METEOR/'native.json', METEOR/'buffers.bin', METEOR/'shaders.json',
                     WEB/'planet-collision/player.js']:
            sources[path] = sha(path)
    elif skill == '033':
        fx = json.loads((SWORD/'source.json').read_text('utf8'))
        check(fx['source'] == (WEB.relative_to(PROJECT)/WEB_SKILLS[skill]['entry']).as_posix()
              and fx['currentDemo'] == [[.12, 'on'], [2, 'single'], [4.1, 'single']] and fx['duration'] == 6.4
              and sorted(s['id'] for s in fx['specs']) == list(range(41)), 'Unexpected sword field source')
        for name, digest in fx['sources'].items():
            sources[PROJECT/name] = digest
        art = (WEB/'sword-domain/data.js').read_text('utf8').split('=', 1)[1]
        blade = json.JSONDecoder().raw_decode(art)[0]['art']['blade']
        sources[SWORD/'steel.png'] = hashlib.sha256(base64.b64decode(blade.split(',')[1])).hexdigest()
        for path in [SWORD/'source.json', SWORD/'silver.glsl', WEB/'sword-domain-v2/references.js']:
            sources[path] = sha(path)
    elif skill == '040':
        fx = json.loads((SUN/'source.json').read_text('utf8'))
        study = json.loads((SUN/'pose-study.json').read_text('utf8'))
        points = WEB/'remaining/art/poses.json'
        poses = json.loads(points.read_text('utf8'))['posePoints']
        cels = ['idle' if i<=18 or i>=149 else 'sword-ready' if i<80 else 'sword-strike' for i in range(217)]
        check(fx['duration']==3.6 and fx['rate']==60 and len(fx['states'])==9
              and study['sourceSha256']==sha(points) and len(study['frames'])==217
              and all(f['cel']==cel and f['sourcePoints']==poses[cel] for f,cel in zip(study['frames'],cels)),
              'Incorrect Sunlight pose source or timing')
        for outfit in ['spartan','ninja']:
            path = PROJECT/f'assets/rigs/{outfit}_sunlight.json'
            bank = json.loads(path.read_text('utf8'))
            check(bank['seconds']==3.6 and len(bank['orders'])==len(bank['hands'])==217
                  and bank['sword_cels']==cels and bank['frames'], f'Incorrect Sunlight pose bank: {outfit}')
            sources[path] = sha(path)
        for name, digest in fx['sources'].items():
            sources[PROJECT/name] = digest
        for cel in ['sword-ready.webp','sword-strike.webp']:
            sources[SUN/cel] = sources[WEB/'remaining/art'/cel]
        for path in [SUN/'source.json', SUN/'pose-study.json', SUN/'sunlight.glsl',
                     WEB/'remaining/moves.js', WEB/'remaining/player.js']:
            sources[path] = sha(path)
    elif skill == '111':
        rig = PROJECT / 'assets/rigs/ninja_amaterasu.json'
        sources[rig]=sha(rig)
        sources[PROJECT/'assets/presentation/fx/amaterasu/eye-input.png'] = sha(ANIMATION/'work/spartan-28/eye-input.png')
        sources[entry] = json.loads(rig.read_text('utf8'))['source_sha256']
    elif skill == '123':
        fx = json.loads(KAME.read_text('utf8'))
        arena=(WEB/'dragon-vfx/kame-arena.js').read_text('utf8')
        scale=re.search(r'const fxScale\s*=\s*\[([^]]+)\]',arena)
        check(scale and fx['scale']==[float(v) for v in scale[1].split(',')],
              'Kame native scale differs from the actual web arena')
        check(fx['source'] == (WEB.relative_to(PROJECT)/WEB_SKILLS[skill]['entry']).as_posix()
              and fx['release'] == 2.4 and len(fx['frames']) == 244 and len(fx['take']['layers']) == 14,
              'Unexpected Kame mesh source')
        sources[KAME] = sha(KAME)
        for name, digest in fx['sources'].items():
            path = PROJECT/name
            sources[path] = digest
            if path.suffix == '.png' or path.name == 'material.json':
                sources[KAME.with_name(path.name)] = digest
            elif path.name == 'frames.bin.gz':
                sources[KAME.with_name('frames.bin')] = hashlib.sha256(gzip.decompress(path.read_bytes())).hexdigest()
        for name in ['player.js', 'kame-volume.js', 'arena-stage.js']:
            path = WEB/'dragon-vfx'/name
            sources[path] = sha(path)
    elif skill == '131':
        refs = PROJECT/'tools/rig/action_sources.json'
        sources[refs]=sha(refs)
        ref=json.loads(refs.read_text('utf8'))['131']['fx']
        clip=ref['clips']['anime']
        sources[required_reference(clip)]=clip['sha256']
        shots=sorted((PROJECT/ref['frames']).glob('*.jpg'))
        check(len(shots)==ref['span'][2], 'Incomplete anime storyboard')
        for path in shots:
            sources[path]=sha(path)
        fx = json.loads(RASHOMON.read_text('utf8'))
        check(PROJECT/fx['source'] == entry and fx['variant'] == 'v8'
              and fx['rate'] == 30 and fx['duration'] == 2.24, 'Unexpected Rashomon source')
        sources[entry] = fx['sha256']
        layout = fx['layout']
        check(fx.get('order') == [0,1,2], 'Re-export V8 gates with the outer red door drawn last')
        check(layout['x'] == sorted(layout['x']) and layout['x'][-1] + layout['width'][-1]/2 - fx['anchor'][0] < 330,
              'Third gate overlaps the defending lane')
        sources[RASHOMON] = sha(RASHOMON)
        check(len(fx['gates'])==3, 'Missing door animation')
        for i,gate in enumerate(fx['gates']):
            check(len(gate['poses'])==69 and gate['floor']==fx['anchor'][1]
                  and abs(gate['poses'][37][0]-layout['height'][i])<.1,'Incomplete door motion')
        for layer in ['back','base-blue','base-green','front']:
            for name in fx['layers'][layer]['sheets']:
                sources[RASHOMON.parent/name] = sha(RASHOMON.parent/name)
    elif skill in ('110','133'):
        if skill=='110':
            rig=PROJECT/'assets/rigs/ninja_substitution.json'
            bank=json.loads(rig.read_text('utf8'))
            ref=ANIMATION/'outputs/substitution-motion.json'
            doc=json.loads(ref.read_text('utf8'))
            check(doc['clip_sha256']==sha(rig) and not bank['draft'] and len(doc['target'])==49
                  and doc['study']==json.loads((HERE/'substitution-observation.json').read_text('utf8'))
                  and sum(name.endswith('.webp') for name in bank['sources'])==34,
                  'Missing original substitution reaction or incomplete reference')
            sources[rig]=sha(rig)
            sources[ref]=sha(ref)
            for name,digest in bank['sources'].items():sources[PROJECT/name]=digest
        path=REMAINING/'source.json'
        fx=json.loads(path.read_text('utf8'))
        sources[path]=sha(path)
        sources.update({PROJECT/name:digest for name,digest in fx['sources'].items()})
        path=PROJECT/'assets/rigs/martial_remaining_web.json'
        check(json.loads(path.read_text('utf8'))['source_cels']==['anime-idle','anime-charge','anime-attack'],
              'Wrong remaining actor holds')
        sources[path]=sha(path)
        for file in ['player.js','moves.js','idle.webp','charge.webp','attack.webp','anime-refs/112-strip.png']:
            path=WEB/'remaining'/file
            sources[path]=sha(path)
        check(fx['133']['offsets']==[-71,76] and fx['133']['birthSmoke']==[.58,1.26]
              and fx['110']['release']==.52 and fx['110']['vanishBeforeContact']==.04,'Remaining events changed')
    elif skill == '132':
        fx = json.loads(KIKOHO.read_text('utf8'))
        check(PROJECT/fx['source'] == WEB/'anime-trio/kikoho/effect.js' and len(fx['frames']) == 289
              and fx['rate'] == 60 and fx['duration'] == 4.8, 'Unexpected Kikoho source')
        sources[PROJECT/fx['source']] = fx['sha256']
        shaders = KIKOHO.with_name('shaders.json')
        check(len(json.loads(shaders.read_text('utf8'))) == 4, 'Missing Kikoho programs')
        for path in [KIKOHO, shaders, WEB/'anime-trio/player.js', WEB/'anime-trio/data.js',
                     WEB/'dragon-vfx/kame-volume.js', WEB/'dragon-vfx/arena-stage.js']:
            sources[path] = sha(path)
    elif skill == '140':
        fx = json.loads((SPIRIT/'source.json').read_text('utf8'))
        native = json.loads((SPIRIT/'native.json').read_text('utf8'))
        path=PROJECT/'assets/rigs/martial_spirit.json'
        bank=json.loads(path.read_text('utf8'))
        ref=ANIMATION/'outputs/spirit-motion.json'
        doc=json.loads(ref.read_text('utf8'))
        check(doc['clip_sha256']==sha(path) and len(doc['target'])==395 and not bank['draft']
              and doc['study']==json.loads((HERE/'spirit-observation.json').read_text('utf8'))
              and set(doc['study']['observations'])<=set(doc['cels'])
              and all(max(p[1] for p in bank['palms'][t])<-180 for t in (25,89,103))
              and all(bank['orders'][i].index(9)<bank['orders'][i].index(11) for i in range(105,111))
              and bank['hands'][114][1]>-110, 'Spirit lift, forward pass or downward throw missing')
        sources[ref]=sha(ref)
        check(fx['source'] == (WEB.relative_to(PROJECT)/WEB_SKILLS[skill]['entry']).as_posix()
              and fx['scene']['scenario'] == 'far' and fx['rate'] == 60 and len(fx['frames']) == 401
              and (WEB.relative_to(PROJECT)/'dragon-vfx/arena-stage.js').as_posix() in fx['sources']
              and all(fx[key] == native[key] for key in ('sources', 'scene', 'timeline', 'blocks'))
              and len(fx['blocks']) == 273 and len(native['materials']) == 14
              and len(json.loads((SPIRIT/'shaders.json').read_text('utf8'))) == 13,
              'Unexpected Spirit source or material set')
        for name, digest in fx['sources'].items():
            sources[PROJECT/name] = digest
        for path in [SPIRIT/'source.json', SPIRIT/'native.json', SPIRIT/'buffers.bin', SPIRIT/'shaders.json',
                     WEB/'dragon-vfx/player.js']:
            sources[path] = sha(path)
    elif skill == '142':
        rig=PROJECT/'assets/rigs/ninja_bijuu.json'
        bank=json.loads(rig.read_text('utf8'))
        ref=PROJECT/'tools/animation/outputs/bijuu-motion.json'
        doc=json.loads(ref.read_text('utf8'))
        check(not bank['draft'] and len(bank['orders'])==157 and len(doc['target'])==157
              and doc['clip_sha256']==sha(rig) and sorted(map(int,doc['cels']))==list(range(8,24))
              and doc['study']==json.loads((Path(__file__).parent/'bijuu-observation.json').read_text('utf8'))
              and all(point[0]>55 for point in bank['palms'][24])
              and bank['palms'][24]==bank['palms'][127], 'Bijuu needs its own forward reach inside the beast form')
        sources[rig]=sha(rig)
        sources[ref]=sha(ref)
        for name,digest in bank['sources'].items():
            sources[PROJECT/name]=digest
        fx = json.loads((BIJUU/'source.json').read_text('utf8'))
        check(fx['source'] == (WEB.relative_to(PROJECT)/WEB_SKILLS[skill]['entry']).as_posix()
              and fx['duration'] == 5.85 and fx['rate'] == 60 and len(fx['frames']) == 352
              and fx['settings']['outcome'] == 'hit' and len(fx['blocks']) == 91
              and len(json.loads((BIJUU/'shaders.json').read_text('utf8'))) == 4,
              'Unexpected Bijuu source or material set')
        for name, digest in fx['sources'].items():
            sources[PROJECT/name] = digest
        # The unmodified comparison page owns its original profile. Only
        # the native version uses the independently authored complete head.
        art = BIJUU/'sun-wolf.png'
        check(sha(art) != sources[WEB/'anime-trio/bijuu/art/kurama-side-v1.png'],
              'Native beast must not reuse the old web profile')
        sources[art] = sha(art)
        for path in [BIJUU/'inflow.png', PROJECT/'tools/rig/bake_bijuu_inflow.cjs', BIJUU/'source.json', BIJUU/'buffers.bin', BIJUU/'shaders.json',
                     WEB/'anime-trio/player.js', WEB/'anime-trio/data.js']:
            sources[path] = sha(path)
    else:
        if skill == '112':
            rig = PROJECT/'assets/rigs/martial_sokidan.json'
            bank = json.loads(rig.read_text('utf8'))
            check(bank['emitter'] == {'role': 'left', 'upper': 16, 'lower': 19, 'hand_part': 45},
                  'Sokidan source hand no longer matches the pose bank')
            sources[rig] = sha(rig)
            sources[WEB/'remaining/art/sokidan/motion.json'] = bank['source_sha256']
            fx = json.loads((SOKIDAN/'source.json').read_text('utf8'))
            check(PROJECT / fx['source'] == WEB/'remaining/sokidan.js', 'Unexpected Sokidan source')
            sources[PROJECT / fx['source']] = fx['sha256']
            for name in ['source.json', 'fixtures.json', 'charge.png', 'comet.png', 'impact.png', 'final.png']:
                sources[SOKIDAN/name] = sha(SOKIDAN/name)
            dependencies = ['art/ki-gold-strip.webp']
        elif skill == '120':
            sources[SOLAR] = sha(SOLAR)
            for name, digest in json.loads(SOLAR.read_text('utf8'))['sources'].items():
                sources[PROJECT/name] = digest
            dependencies = []
        else:
            flight = json.loads(FLIGHT.read_text('utf8'))
            check(PROJECT/flight['source'] == WEB/'remaining/flight.js', 'Unexpected flight source')
            sources[FLIGHT] = sha(FLIGHT)
            sources[PROJECT/flight['source']] = flight['sha256']
            dependencies = ['vfx-sprite-particles.js', 'anime-refs/flight-pose.png']
        for name in ['moves.js', 'player.js', 'anime.js', *dependencies]:
            path = WEB / 'remaining' / name
            sources.setdefault(path, sha(path))
    if skill in ('031','033'):
        rig=PROJECT/f'assets/rigs/spartan_{skill}_cast.json'
        bank=json.loads(rig.read_text('utf8'))
        ref=ANIMATION/f'outputs/cast-{skill}.json'
        doc=json.loads(ref.read_text('utf8'))
        check(doc['clip_sha256']==sha(rig) and not bank['draft'] and len(doc['target'])==(145 if skill=='031' else 121)
              and doc['study']==json.loads((HERE/'cast-observations.json').read_text('utf8'))[skill]
              and list(map(int,doc['cels']))==doc['study']['frames'], 'Missing cast source or reference')
        sources[rig]=sha(rig)
        sources[ref]=sha(ref)
        for name,digest in bank['sources'].items():sources[PROJECT/name]=digest
    if skill in ('111','131'):
        tag='amaterasu' if skill=='111' else 'rashomon'
        rig=PROJECT/f'assets/rigs/ninja_{tag}.json'
        bank=json.loads(rig.read_text('utf8'))
        ref=ANIMATION/f'outputs/ninja-motion-{skill}.json'
        doc=json.loads(ref.read_text('utf8'))
        review=HERE/'ninja-cast/review.json'
        check(not bank['draft'] and doc['clip_sha256']==sha(rig)
              and len(doc['shots'])==(61 if skill=='111' else 15)
              and len(doc['target'])==len(bank['orders'])
              and doc['guide']==json.loads((HERE/(tag+'-study.json')).read_text('utf8'))
              and json.loads(review.read_text('utf8'))[skill]['keys']==16,
              f'Incomplete costume or motion study: {skill}')
        if skill=='131':
            # Gesture cels stop at #50. The same source continues through the
            # full formation and partial withdrawal. Keep its event mapping.
            web=(WEB/'rashomon-v8.html').read_text('utf8')
            selected,_=json.JSONDecoder().raw_decode(web.split('const selected = ')[1])
            shots=[[s['local'],s['frame'],s['image']] for s in selected]
            check(shots[:15]==doc['shots'] and [s[1] for s in shots[15:]]==[73,78,110,116,125,128,134,149]
                  and all(a[0]<b[0] for a,b in zip(shots,shots[1:])), 'Rashomon reference discontinuity')
            formation=ref.with_name('rashomon-formation.json')
            check(json.loads(formation.read_text('utf8'))==shots[15:], 'Re-export mobile door frames')
            sources[formation]=sha(formation)
            for i in range(5):
                order=bank['orders'][i]
                check(order.index(8)<order.index(6)<order.index(11)
                      and doc['target'][0][1][-1][1]<doc['target'][0][1][1][1],
                      'Rashomon: missing raised hand or far forearm hidden behind jacket')
        else:
            check(doc['target'][20][0][-1][1]<-180 and doc['target'][79][0][-1][0]>0,
                  'Amaterasu: late face contact or wrist crossed the waist')
        sources[review]=sha(review)
        sources[ref]=sha(ref)
        sources.update({PROJECT/name:digest for name,digest in bank['motion_inputs'].items()})
    sources.update(pose_hashes(skill))
    for path, digest in sources.items():
        check(sha(path) == digest, f'Web source changed: {path}')
    return {path.relative_to(PROJECT).as_posix(): digest for path, digest in sources.items()}


def check_hold_space(skill,folder,frames,data=None,runtime=PROJECT):
    if skill=='120':
        for f in frames:
            a,b=f['positions']
            check(a[0]<b[0], f"Actors crossed during Solar Flare at {f['time']}")
            for side, effective in enumerate(data['effective']):
                if effective=='120':
                    home=frames[0]['positions'][side]
                    pos=f['positions'][side]
                    if f['time']<=1.32 or f['time']>=2.63:
                        check(all(abs(x-y)<.001 for x,y in zip(pos,home)),f"Solar drift at {f['time']}")
                    if 1.32<f['time']<1.54 or 1.98<f['time']<2.63:
                        check(pos[1]<home[1], 'Ground slide during Solar crossing')
                    if 1.32<f['time']<1.405:
                        check(f['poses'][side][1]=='Run', 'Solar must launch with the dash')
                    if abs(f['time']-1.55)<.001:
                        event=next(e for e in data['events'] if e['source']==side)
                        strike='MartialLight' if event['hit'] else 'MartialWhiff'
                        check((pos[0]-home[0])*(1-2*side)>0 and f['poses'][side][1:3]==[strike,8]
                              and event['_native_contact']==1.54 and len(event['_native_point'])==3,
                              'Missing Solar contact or follow-up punch')
                        target=event['target']
                        check(f['hp'][target]==event['after'][target]['hp'], 'Solar damage out of sync')
        log=folder.with_suffix('.log').read_text('utf8')
        check(log.count('SOLAR_CONTACT_OK ')==data['effective'].count('120'),'Unchecked Solar contact')
    if skill=='122':
        from PIL import Image
        # In the fixed single-sided front camera, the old hair touched the
        # HUD at row 85. Require air between the HUD and the actual hair.
        with Image.open(folder/frames[30]['image']) as image:
            hair=image.convert('RGB').crop((275,85,440,185))
            first=next((i//hair.width for i,c in enumerate(hair.getdata()) if max(c)<27),None)
            check(first is not None and first>=10,'Flight silhouette obscured by HUD')


def check_potion(data, events):
    check(data['duration']==4 and len(events)==data['effective'].count('010')
          and all(data['effective'][event['source']]=='010' for event in events),
          'Missing or duplicate self heal')
    for event in events:
        side = event['source']
        before = data['before'][side]['hp']
        after = event['after'][side]['hp']
        check(not event['hit'] and event['delay']==0 and event['_native_contact']==1.16
              and data['prepared'][side]['hp']==before and after==before+1
              and all(frame['hp'][side]==(before if frame['time']<1.16 else after) for frame in data['frames']),
              f'Missing or mistimed self heal: {side}')
        check(all(data['frames'][i]['poses'][side][1]=='PotionWeb' for i in (13,20,24,31,42)),
              f'Missing potion cast: {side}')


def bow_timing(skill, mode, release, contact):
    # The original public seek control is a 30 fps slider. Line up the first
    # available sample after each event, keeping the exact seconds for audit.
    wall = skill == '041'
    reference = json.loads((BOW/'source.json').read_text('utf8'))['sourceEvents'][skill][mode]
    check(skill in ('012','041') and mode in ('hit','block','miss')
          and release == reference['release'] and release == (1.88 if wall else 1.2),
          'Unexpected crossbow release or mode')
    shot = ceil(release*FPS)/FPS
    arrival = ceil(contact*FPS)/FPS
    anchors = [[0,0], [shot,ceil(release*30)/30], [arrival,ceil(reference['contact']*30)/30], [4,4]]
    check(all(a<c and b<d for (a,b),(c,d) in zip(anchors, anchors[1:])), 'Invalid crossbow event order')
    phases = ([[.35, '持弩'], [1.2, '驻守'], [1.8, '瞄准']] if wall
              else [[.35, '上弦'], [1.05, '瞄准']])
    phases += [[shot,'射出'], [arrival,{'hit':'命中','miss':'落空','block':'格挡'}[mode]]]
    if mode == 'block':
        phases.append([arrival+.1,'反弹'])
    phases.extend([[2.8 if wall else 2.5,'收弩'], [4,'回到选招']])
    return {'source_target':680, 'source_mode':mode, 'source_events':reference, 'native_release':release,
            'native_contact':contact, 'event_map':anchors, 'phases':phases}


def check_shield_reach(single, stacked):
    # In both frontal cases the same hand (or shield rim) reaches the
    # opponent. A block moves the stop point from 15 source pixels before
    # the target to the outer edge of the frontmost retained shield.
    outline = json.loads((PROJECT/'assets/presentation/props/shield-outline.json').read_text('utf8'))
    scale = 101 / max(outline['size'])
    center = 48 + 21*(len(stacked['prepared'][1]['shields'])-1)
    shifts = [center+(outline['size'][0]/2-left)*scale-15*1.6 for left,_ in outline['rows']]
    def reach(data):
        return data['frames'][0]['positions'][1][0]-data['frames'][31]['positions'][0][0]
    shift = reach(stacked)-reach(single)
    check(min(shifts)-.01<=shift<=max(shifts)+.01, f'Melee ignored shield outline: shift {shift:.3f}')


def check_rush(data, sides, suffix=''):
    skill = data['id']
    previous = data['prepared']
    modes = {}
    check(data['duration']==4 and data['lead']==0 and data['shot_release']==0,
          'Incorrect melee duration or erroneous arrow timestamp')
    for event in data['events']:
        side, target = event['source'], event['target']
        if side in sides:
            hp = event['after'][target]['hp']-previous[target]['hp']
            mode = 'miss' if not event['hit'] else 'hit' if hp<0 else 'block'
            check(side not in modes and event['kind']=='attack' and target==1-side and event['delay']==0
                  and abs(event['_native_contact']-1.54)<1e-5 and event['source_mode']==mode
                  and 'shot_release' not in event and (hp<0 if mode=='hit' else hp==0),
                  f'Incorrect {skill} contact on side {side}')
            modes[side] = mode
        previous = event['after']
    check(sorted(modes)==sides and modes[sides[0]]==data['source_mode'], 'Missing rush or wrong source mode')
    frames = data['frames']
    for side in sides:
        check(all(frames[tick]['poses'][side][1]=='ShieldMeleeWeb' for tick in (8,15,24,30)),
              f'Missing rush pose on side {side}')
        if skill=='023':
            check(data['prepared'][side]['shields'], 'No equipped shield for shield bash')
        home = frames[0]['positions'][side][0]
        near = frames[31]['positions'][side][0]
        check((near-home)*(1-2*side)>0 and abs(frames[20]['positions'][side][0]-home)<.01
              and abs(frames[53]['positions'][side][0]-home)<.01, f'Invalid approach or retreat on side {side}')
    check(all(f['positions'][0][0]<f['positions'][1][0] for f in frames), 'Melee actors crossed during contact')
    mode = modes[sides[0]]
    scope = {}
    if suffix=='-dig':
        check(mode=='miss' and data['native_visuals']==[{'source':1,'id':'011','duration':4}],
              'Expected a genuine dig dodge')
        check_dig_curve(data,1)
        scope['note'] = '网页用跳跃演示落空。实机对手使用挖地，在接触时已没入地下。'
    elif suffix=='-stacked':
        setup = data['setup_turns']
        check(mode=='block' and [turn['selected'] for turn in setup]==[['003',k] for k in ('030','002','002','002')]
              and len(data['before'][1]['shields'])==3 and len(data['prepared'][1]['shields'])==3,
              'Missing persistent shield setup or block')
        remaining = len(data['events'][-1]['after'][1]['shields'])
        for frame in frames:
            # The martial guard uses bare forearms, not the status shield sprite.
            expected = 0 if frame['poses'][1][0]=='martial' else (3 if frame['time']<1.54 else remaining)
            check(frame['shield_slots'][1]==expected,
                  f'Incorrect shield count at {frame["time"]:.2f}s, expected {expected}')
        scope['setup_moves'] = [turn['selected'] for turn in setup]
        scope['note'] = '实机对手先用盾墙，再连续三回合格挡。本段只展示三层盾抵挡攻击的回合。'
    elif len(sides)==2:
        scope['note'] = '实机双方同时前进，网页只演示左侧进攻。'
    return {**scope,'source_mode':mode,'source_target':680,'phases':[
        [.45,'举盾' if skill=='023' else '蓄力'],[.7,'盾光' if skill=='023' else '聚光'],
        [1.1,'突进'],[1.5,'贴近'],[1.55,{'hit':'命中','block':'格挡','miss':'落空'}[mode]],
        [1.65,'弧光'],[2.05,'撤回'],[2.65,'归位'],[4,'回到选招']]}


def guard_case(data, sides):
    check(data['duration']==4 and data['lead']==0
          and data['native_visuals']==[{'id':'013','source':i,'duration':4} for i in sides]
          and all(data['prepared'][i]['shields'] for i in sides)
          and all(data['frames'][n]['poses'][i][1]=='GuardWeb' for i in sides for n in (9,15,26,43)),
          'Missing guard pose, shield or passive track')
    phases = [[.45,'举盾'],[.7,'持盾']]
    if len(sides)==2:
        check(not data['events'] and data['shot_release']==0, 'Unexpected shot with two guards')
        return {'phases':phases+[[4,'回到选招']], 'note':'双方均选反射盾，实机没有来箭。'}
    shooter = 1-sides[0]
    check(len(data['events'])==1, 'Expected one reflected shot')
    event = data['events'][0]
    check(event['kind']=='reflect' and event['hit'] and event['source']==event['target']==shooter
          and event['source_mode']==data['source_mode']=='hit' and event['delay']==0
          and event['shot_release']==data['shot_release']==1.2, 'Wrong reflected shot owner or release')
    before = [s['hp'] for s in data['prepared']]
    after = [s['hp'] for s in event['after']]
    contact = event['_native_contact']
    check(after[shooter]<before[shooter] and after[sides[0]]==before[sides[0]]
          and all(f['hp']==(after if f['time']+1e-5>=contact else before) for f in data['frames']),
          'Reflected damage must reach only the shooter on return')
    source = json.loads((GUARD/'source.json').read_text('utf8'))['sourceEvents']
    actual = {'release':event['shot_release'],'intercept':event['_native_intercept'],'contact':contact}
    anchors = [[0,0],[.7,.7]]
    for key, label in [('release','来箭'),('intercept','折返'),('contact','反击命中')]:
        at = ceil(actual[key]*FPS)/FPS
        anchors.append([at,ceil(source[key]*30)/30])
        phases.append([at,label])
    anchors.append([4,4])
    check(all(a<c and b<d for (a,b),(c,d) in zip(anchors, anchors[1:])), 'Wrong reflection timing')
    return {'source_target':680,'source_mode':'hit','source_events':source,'native_events':actual,
            'event_map':anchors,'phases':phases+[[4,'回到选招']]}


def check_bow_evade(data, target, contact, runtime=PROJECT):
    # Ensure the real 001 pose is airborne on both sides of the crossing.
    # A rule miss alone also passed when the actor had landed before launch.
    frames = data['frames']
    ground_y = frames[0]['positions'][target][1]
    crossing = ceil(contact*FPS)
    for frame in frames[crossing-1:crossing+1]:
        check(frame['poses'][target][1]=='Jump' and frame['positions'][target][1]<ground_y-.001,
              f'Crossbow passes a grounded defender at {frame["time"]:.3f}s')
    outfit = frames[0]['poses'][target][0]
    clip = json.loads((runtime/f'assets/rigs/{outfit}_jump.json').read_text('utf8'))
    peak = (clip['intro']+clip['peak'])/clip['fps']
    starts = data.get('jump_starts',[])
    check(len(starts)==2 and abs(starts[target]-max(0,contact-peak))<1e-5,
          'Wrong jump start for arrow crossing')
    apex = min(range(len(frames)),key=lambda i:frames[i]['positions'][target][1])
    check(abs(frames[apex]['time']-contact)<=1/FPS and abs(frames[-1]['positions'][target][1]-ground_y)<.001,
          'Crossbow dodge did not peak at crossing or return to ground')


def bow_case(data, sides, runtime=PROJECT):
    # A defender may have its own healing event. Compare the HP delta of
    # this particular arrow, not the net change over the turn.
    previous = data['prepared']
    shots = {}
    transfers = []
    for event in data['events']:
        actor, target = event['source'], event['target']
        if actor in sides and '_native_contact' in event:
            delta = event['after'][target]['hp']-previous[target]['hp']
            mode = 'miss' if not event['hit'] else 'hit' if delta<0 else 'block'
            check(actor not in shots and event['source_mode']==mode and event['delay']==0
                  and (delta<0 if mode=='hit' else delta==0), f'Incorrect arrow state: side {actor}')
            # The source's fading embedded bolt plays behind the victim for
            # .42 s. Only then can the persistent rule marker take over.
            handoff = event['_native_contact']+(.42 if mode=='hit' else 0)
            check(abs(event.get('_native_arrow_finish',-1)-handoff)<1e-5, 'Unexpected embedded arrow handoff')
            transfers.append((target,handoff,event['after'][target]['arrows']-previous[target]['arrows']))
            shots[actor] = event
        previous = event['after']
    check(data['duration']==4 and sorted(shots)==sides, 'Incomplete crossbow turn')
    shot = shots[sides[0]]
    target = shot['target']
    opponent = data['effective'][target]
    if opponent=='001':
        check(shot['source_mode']=='miss', 'Crossbow hit a jumping opponent')
        check_bow_evade(data,target,shot['_native_contact'],runtime)
    if opponent=='010':
        check(shot['source_mode']=='block' and data['prepared'][target]['shields'],
              'Missing prepared potion shield or crossbow block')
        check_potion(data,[event for event in data['events'] if event['source']==target])
    check(data['source_mode']==shot['source_mode'] and data['shot_release']==shot['shot_release']
          and data['lead']==0, 'Crossbow scene metadata does not match primary shot')
    for frame in data['frames']:
        arrows = [state['arrows'] for state in data['prepared']]
        for target,handoff,delta in transfers:
            if frame['time']>=handoff:
                arrows[target] += delta
        check(frame.get('arrow_icons')==[min(max(n,0),8) for n in arrows],
              f'Unexpected persistent arrow at {frame["time"]:.3f}s')
    timing = bow_timing(data['id'], shot['source_mode'], shot['shot_release'], shot['_native_contact'])
    if opponent=='001':
        timing['jump_starts'] = data['jump_starts']
        timing['note'] = '实机按弩箭经过的时刻安排已有跳跃动作。网页使用演示跳跃。'
    elif opponent=='010':
        timing['note'] = '实机对手使用爱心盾。网页的格挡模式只演示挡箭和反弹。'
    return timing


def check_charge_pose(frames,side,cels,costume='martial'):
    # Compare pose identities, not indices. A tiny negative clock drift can
    # leave 2.20 s on seal (131) even though the source released at tick 132.
    for frame in frames[:-1]:
        outfit, motion, index = frame['poses'][side][:3]
        tick = round(frame['time']*60)
        if tick>=186:
            check(outfit==costume and motion=='Idle',f'Charge not released: {frame["image"]}')
            continue
        check(index==tick,f'Wrong {costume} charge frame {index} at {tick}')
        pose=cels[tick]
        check(outfit==costume and motion=='ChargeWeb' and 0<=index<len(cels) and cels[index]==pose,
              f'Wrong web charge pose at {frame["image"]}: expected {pose}, got {outfit} {motion} {index}')


def check_charge_layers(folder,frames,side):
    # Only the fixed frontal camera. Compare the two sides of the white rim
    # and the low spark fan to the same court before ignition. A bright outline
    # alone, a floor-clipped fan, and a solid actor-shaped glow fail separately.
    from PIL import Image, ImageChops
    def read(index):
        with Image.open(folder/frames[index]['image']) as im:
            check(im.size==(1280,720),'Unexpected charge viewport')
            im = im.convert('RGB')
            return im.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if side else im
    base = read(9)
    for index in (18,30,41):
        im = read(index)
        for label,rect in [('left rim',(80,265,240,525)), ('right rim',(400,265,550,525)),
                           ('foot sparks',(230,560,410,650))]:
            area = im.crop(rect)
            r,g,b = area.split()
            bright = ImageChops.darker(r,ImageChops.darker(g,b)).point(lambda x:255 if x>205 else 0)
            diff = ImageChops.subtract(area,base.crop(rect)).convert('L')
            count = sum(ImageChops.darker(bright,diff).histogram()[46:])
            check(count>500,f'Missing {label} at {frames[index]["image"]}: {count=}')
        r,g,b = im.crop((250,265,400,540)).split()
        visible = sum(ImageChops.lighter(r,ImageChops.lighter(g,b)).histogram()[:40])
        check(visible>500,f'Charge glow hides the fighter at {frames[index]["image"]}: {visible=}')


def common_profile(data):
    check(data.get('presentation_profile')=='web_common_candidate' and data['lead']==0,
          'Expected a web common candidate')
    visuals = data['native_visuals']
    expected = [(i,k,3.1 if k=='003' else 4) for i,k in enumerate(data['effective']) if k in ('001','003','002','011')]
    check([(v['source'],v['id'],v['duration']) for v in visuals]==expected and data['native_scene_count']==2
          and data['duration']==(3.1 if data['effective']==['003','003'] else 4),
          'Wrong common candidate layers or duration')
    for v in visuals:
        if v['id']=='003':
            check(v['field_priorities']==[-2]*5+[2]*5 and v['actor_priority']==-1 and v['pixel_unit']>0,
                  'Changed charge source ordering or scale')
    return {'presentation_profile':data['presentation_profile'],'native_visuals':visuals}


def common_guard_case(data, sides):
    for side in sides:
        check(data['prepared'][side]['shields'] and data['gain_times'][side]==.55
              and all(f['poses'][side][1]=='CommonGuardWeb' for f in data['frames'][:-1]),
              'Missing the web shield pose or guard')
    timing = {'source_mode':'block','source_target':680}
    if len(sides)==2:
        return {**timing,'note':'实机双方都举盾，没有来箭。网页固定演示射击。'}
    event, = data['events']
    side, = sides
    check(event['source']==1-side and event['target']==side and event['hit'] and event['_web_common_guard']
          and data['source_mode']==event['source_mode']=='block' and event['shot_release']==data['shot_release']==1.2
          and event['after'][side]['hp']==data['before'][side]['hp'], 'Unexpected common shield impact')
    # common.js uses a 55 px elliptical shield. The bolt tip travels from
    # x=680-57 to the near intersection with the target at y=-71.
    rim = 31+27.5*(1-(20/(55*156/256))**2)**.5
    at = .94+(680-57-270-rim)/1800
    contact = ceil(event['_native_contact']*FPS)/FPS
    check(contact>1.2 and contact<2.4,'Shot outside the shield interval')
    return {**timing,'source_events':{'release':.94,'contact':at},
            'phases':[[.6,'举盾'],[1.2,'来箭'],[contact,'格挡'],[2.4,'撤盾'],[4,'复位']],
            'event_map':[[0,0],[1.2,ceil(.94*30)/30],[contact,ceil(at*30)/30],[2.4,2.4],[4,4]],
            'note':'按原网页来箭与实机十字弩的离弦、挡箭时刻对齐。'}


def check_saiyan_layers(folder,frames,side):
    # anime.js draws the actor over the entire flame sheet. Compare each
    # pose outside the 1.14–1.63s flash to the same actor after the fire clears.
    from PIL import Image, ImageChops
    def silhouette(index):
        with Image.open(folder/frames[index]['image']) as im:
            check(im.size==(1280,720),'Unexpected transformation viewport')
            if side:
                im = im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            r,g,b = im.crop((205,300,440,541)).convert('RGB').split()
        return sum(ImageChops.lighter(r,ImageChops.lighter(g,b)).histogram()[:35])
    end = silhouette(39)
    for index in (14,22,33,36):
        count = silhouette(index)
        check(end>0 and count>end*.5, f'Flames cover the fighter at {frames[index]["image"]}: {count=} {end=}')


def shield_interior(crop):
    # Projected court color of the source (166,118,42) shield interior.
    from PIL import Image, ImageChops
    r,g,b = ImageChops.difference(crop,Image.new('RGB',crop.size,(175,117,24))).split()
    return ImageChops.lighter(ImageChops.lighter(r,g),b).point(lambda v:255 if v<=3 else 0)


def check_guard_contact(folder, frames, event):
    # Losing a shield point must not remove the held prop on the contact frame.
    from PIL import Image
    x,y = map(round,event['_native_screen'])
    tick = ceil(event['_native_contact']*FPS)
    areas = []
    for index in (tick-1,tick):
        with Image.open(folder/frames[index]['image']) as im:
            crop = im.crop((x-150,y-85,x+150,y+120)).convert('RGB')
        areas.append(shield_interior(crop).histogram()[255])
    check(areas[0]>500 and areas[1]>areas[0]*.7,
          f'Shield missing at arrow contact: {frames[tick]["image"]}, {areas=}')


def check_power_shield(folder, frames, side):
    # The same 64 x 78 authored shield is held across the turn boundary.
    # Reusing the old stock UVs made its flat gold interior almost 10x larger.
    from PIL import Image
    def interior(index):
        with Image.open(folder/frames[index]['image']) as im:
            check(im.size==(1280,720),'Unexpected Spartan viewport')
            if side:
                im = im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            crop = im.crop((180,300,535,555)).convert('RGB')
        mask = shield_interior(crop)
        return mask.histogram()[255],mask.crop((140,0,355,255)).histogram()[255]
    (before,_),(raised,_),(strike,_),(held,_),(reset,front) = map(interior,(20,21,41,-2,-1))
    check(before<held*.1 and held*.5<=raised<=held*1.5, 'Expected shield to appear at 1.05s')
    check(held>0 and held*.5<=strike<=held*1.5 and held*.5<=reset<=held*1.5,
          f'Spartan shield lost or resized across reset: {strike=} {held=} {reset=}')
    # Idle's shield socket (143) is forward of its foot pivot (x=320).
    # Reusing the attack clip palm index would attach the shield to the rear fist.
    check(front>reset*.9, f'Spartan shield changed hands on reset: {front=} {reset=}')


def check_wallshot_flight(folder, frames, side):
    # Before contact the only moving element between the two fighters is
    # the bolt. Aiming at muzzle height used to put the flash above the head.
    from PIL import Image, ImageChops
    def center_strip(index):
        with Image.open(folder/frames[index]['image']) as im:
            check(im.size==(1280,720),'Expected full battle viewport for arrow check')
            if side:
                im = im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            return im.crop((480,200,825,420)).convert('RGB')
    background = center_strip(37)
    def bolt_center(index):
        delta = ImageChops.difference(background,center_strip(index))
        box = delta.point(lambda v:255 if v>30 else 0).getbbox()
        check(box and 30<box[2]-box[0]<100, f'No isolated bolt at {frames[index]["image"]}')
        return (box[0]+box[2])/2,(box[1]+box[3])/2
    x1,y1 = bolt_center(39)
    x2,y2 = bolt_center(40)
    check(x2>x1 and y2-y1>20, f'Wallshot is not descending: {x1,y1} to {x2,y2}')


def palisade_case(data, folder, sides, suffix, runtime):
    shoot = suffix in WALLSHOT_VIEWS
    frames = data['frames']
    for side in sides:
        end = data['post_reset'][side]
        check(('城墙' in data['before'][side]['buffs'])==shoot and '城墙' in data['prepared'][side]['buffs']
              and end['wall_field'] and end['wall_visible']==(suffix!='-clean')
              and end['location']=='1' and '城墙' in end['buffs'], 'Incorrect wall ownership or retention')
        for frame in frames:
            progress = 1 if shoot else min(1,max(0,(frame['time']-.67)/(1.2-.67)))
            y = end['home_y']-150*progress**2*(3-2*progress)
            check(abs(frame['positions'][side][1]-y)<.02, f'Wrong wall height: {frame["image"]}')
        motion = 'WallbowWeb' if shoot else 'WallBuildWeb'
        check(all(frames[k]['poses'][side][1]==motion for k in (9,17,24,37,41,57)),f'Missing {motion}')
    if not shoot:
        check(not data['setup_turns'] and not data['shot_release'] and all(f['hp']==frames[0]['hp'] for f in frames),
              'Wall construction must not invent an attack')
        return {}
    side, = sides
    setup, = data['setup_turns']
    check(setup['selected']==(['003','041'] if side else ['041','003']) and not setup['events']
          and '城墙' in setup['prepared'][side]['buffs'] and data['duration']==4
          and {'source':side,'id':'041','duration':0} in data['native_visuals']
          and data['native_scene_count']==(3 if '010' in data['selected'] else 2)
          and all(e.get('source_variant')=='wall' for e in data['events'] if e['source']==side),
          'Missing wall construction or retained field during later 012')
    timing = bow_case(data,sides,runtime)
    if timing['source_mode']=='hit':
        check_wallshot_flight(folder,frames,side)
    timing['setup_moves'] = [setup['selected']]
    timing['note'] = '城墙已在上回合建成，按离弦和接触时刻对照。'+timing.get('note','')
    return timing


def sokidan_timing(data):
    cases = json.loads((SOKIDAN/'fixtures.json').read_text('utf8'))
    reference = next(case for case in cases if case['name'] == 'normal')['samples'][-1]
    events = [event for event in data['events'] if '_native_contact' in event]
    tracks = data['native_hits']
    check(len(tracks) == len(events) == data['effective'].count('112'), 'Missing Sokidan track')
    for event, hits in zip(events, tracks):
        check(event['hit'] and len(hits) == 6 and event['delay'] == 0
              and abs(hits[0]-event['_native_reaction']) < .00001
              and abs(hits[-1]-event['_native_contact']) < .00001, 'Unexpected Sokidan contacts')
    hits = tracks[min(range(len(events)), key=lambda i: events[i]['source'])]
    release = reference['release']
    check(len(reference['hits']) == 6 and release == 1 and data['duration'] == 4, 'Unexpected Sokidan timeline')
    # Map first visible hit samples, not rounded times that can precede the impact.
    contacts = [[ceil(t*FPS)/FPS, ceil(hit['at']*30)/30] for t, hit in zip(hits, reference['hits'])]
    anchors = [[0, 0], [release, release], *contacts, [4, 4]]
    check(all(a < c and b < d for (a,b),(c,d) in zip(anchors, anchors[1:])), 'Out-of-order Sokidan hits')
    phases = [[.15, '准备'], [.45, '托球'], [release, '离手']]
    phases += [[t, label] for (t,_), label in zip(contacts, ['首击', '二击', '三击', '四击', '五击', '贯穿'])]
    return {'event_map': anchors, 'phases': [*phases, [3, '收势']], 'native_hits': tracks}


def projectile_timing(data, events):
    primary = min(events, key=lambda event: event['source'])
    hits = [event['_native_contact'] for event in events]
    contact, end = primary['_native_contact'], data['duration']
    if data['id'] == '140':
        impact = json.loads((SPIRIT/'source.json').read_text('utf8'))['timeline']['impactAt']
        check(end >= 394/60, 'Incomplete Spirit motion')
        anchors = [[0, 0], [103/60, 1.57], [1.9, 2]]
        phases = [[.2, '举臂'], [.55, '汇气'], [1.5,'后仰'], [1.75, '前送'], [1.8,'前挥'], [1.9, '投出']]
        after = [(.32, '高光'), (.67, '白闪'), (.99, '漩涡'), (1.89, '尘浪')]
    else:
        fx = json.loads((BIJUU/'source.json').read_text('utf8'))
        impact = fx['frames'][-1]['state']['bijuu']['hit']['time']
        check(end == fx['duration'], 'Incomplete Bijuu effect')
        anchors = [[0, 0], [2.12, 2.12]]
        phases = [[.55, '显形'], [1.15, '汇聚'], [1.45, '合流'], [1.80, '暗壳'], [2.15, '出射']]
        after = [(.1, '白闪'), (.3, '冲击'), (.75, '外抛'), (1.6, '余火')]
    check(all(event['delay'] == 0 and anchors[-1][0] < event['_native_contact'] < end
              for event in events), 'Invalid projectile release or impact')
    # Keep the real contact time in the mapping. Only the UI buttons snap to video samples.
    anchors.extend([[contact, impact], [end, impact+(end-contact)]])
    phases.append([ceil(contact*FPS)/FPS, '接触'])
    phases += [[round((contact+age)*FPS)/FPS, label] for age, label in after if contact+age < end]
    return {'event_map': anchors, 'native_contacts': hits, 'phases': [*phases, [end, '复位']]}


def meteor_timing(data, events, sides):
    fx = json.loads((METEOR/'source.json').read_text('utf8'))
    ground, arrivals, end = fx['contact'], fx['arrivals'], fx['duration']
    check(data['native_scene_count'] == 1 and len(events) == len(data['events']) == 2
          and sorted(event['target'] for event in events) == [0, 1] and data['duration'] == end,
          'Meteor must have one scene and two contacts')
    # Project both starting positions into the shared source coordinate system.
    x, _, z = fx['collision']
    left, right = data['frames'][0]['positions']
    center = (left[0]+right[0])/2
    contacts = [0, 0]
    for event in events:
        side = event['target']
        at = contacts[side] = event['_native_contact']
        px = 497 + ((left, right)[side][0]-center)/1.6
        check(event['hit'] and event['kind'] == 'attack' and event['source'] != side and event['delay'] == 0
              and abs(at-(ground+hypot(px-x,z)/1050)) < .00001 and event['_native_reaction'] == at
              and event['_native_finish'] == end and event['after'][side]['hp'] == 0,
              f'Incorrect Meteor contact: side {side}')
        for index, frame in enumerate(data['frames'][:-1]):
            hit = frame['time'] >= at
            pose = frame['poses'][side]
            expected = 'Defeat' if hit else ('MeteorCast' if side in sides else 'Idle')
            check(frame['hp'][side] == (0 if hit else data['before'][side]['hp'])
                  and pose[1] == expected and (expected != 'MeteorCast' or pose[2] == index*3),
                  f'Incorrect Meteor hit sample: side {side}, time {frame["time"]}')
    # The two arrivals are closer than one 20 Hz video frame. Keep both exact event times.
    anchors = [[0, 0], [ground, ground], *sorted([t, a] for t, a in zip(contacts, arrivals)), [end, end]]
    check(all(a < c and b < d for (a,b),(c,d) in zip(anchors, anchors[1:])), 'Out-of-order Meteor arrivals')
    return {'native_scene_count': 1, 'terminal': data['terminal'], 'native_contacts': contacts,
            'source_arrivals': arrivals, 'event_map': anchors}


def sword_setup(data, sides, clean):
    check(data['duration'] == 2 and data['native_scene_count'] == len(sides)
          and data['terminal']['kind'] == 'next_turn' and data['terminal']['phase'] == 1
          and not data['terminal']['end_visible'], 'Unexpected sword field setup or end')
    for side, state in enumerate(data['post_reset']):
        owns = side in sides
        check('无限' not in data['before'][side]['buffs'] and ('无限' in data['prepared'][side]['buffs']) == owns
              and ('无限' in state['buffs']) == owns and state['sword_field'] == owns
              and state['sword_visible'] == (owns and not clean)
              and (state['sword_clock'] >= 2 if owns else state['sword_clock'] == 0),
              f'Incorrect sword field persistence: side {side}')
    clock = data['post_reset'][sides[0]]['sword_clock']
    return {'terminal': data['terminal'], 'native_scene_count': len(sides), 'field_clock': clock,
            'event_map': [[0, 0], [2-1/FPS, 2-1/FPS], [2, clock]],
            'note': f'本段只展示初施。选招时剑阵时钟为 {clock:.3f} 秒，原网页已关闭自动出剑。'}


def verify_endpoint(folder, name, data, log):
    states = data.get('post_reset', [])
    final = data['frames'][-1]
    check(len(states) == len(final['poses']) == len(final['hp']) == 2 and
          f'NATIVE_POST_RESET_OK {name} ' in log, f'Missing post-reset capture: {name}')
    draw = data['id'] == '031'
    if draw:
        check(data['terminal'] == {'kind': 'result', 'phase': 3, 'end_visible': True, 'winner': -1, 'result': '平局'}
              and final['hp'] == [0, 0], 'Missing Meteor draw result')
    for side, state in enumerate(states):
        # finish_duel preserves both lethal reactions on a simultaneous KO.
        expected = 'Defeat' if final['hp'][side] <= 0 else 'Idle'
        check(state['motion'] == expected and final['poses'][side][:2] == [state['outfit'], expected],
              f'Unfinished terminal pose: {name} side {side}')
        if data['id'] == '131':
            check(state['doors'] == state['expected_doors'], f'Missing gate markers: {name} side {side}')
        if 'location' in state:
            airborne = '滞空' in state['buffs'] or '城墙' in state['buffs']
            check(state['location'] == ('1' if airborne else '0') and
                  abs(final['positions'][side][1]-state['position_y']) < .001 and
                  abs(state['position_y']-state['home_y']+(150 if airborne else 0)) < .001,
                  f'Unexpected post-reset position: {name} side {side}')
    proof = folder / (name+'-post-reset.png')
    check(sha(proof) == sha(folder/final['image']), f'Terminal image differs from reset: {name}')
    return proof


def lifesteal_case(data, sides, suffix, runtime):
    frames = data['frames']
    if suffix=='-drain':
        setup, = data['setup_turns']
        event, = data['events']
        heal, = event['feedback']
        before = [actor['hp'] for actor in data['prepared']]
        after = [actor['hp'] for actor in event['after']]
        check(setup['selected']==['022','003'] and '吸血' in setup['prepared'][0]['buffs']
              and not setup['events'] and '吸血' in data['before'][0]['buffs']
              and heal==dict(kind='heal',side=0,unit=-1,amount=after[0]-before[0])
              and 0<heal['amount']==before[1]-after[1]
              and all(f['hp']==(before if f['time']<event['_native_contact'] else after) for f in frames),
              'Missing real follow-up lifesteal or incorrect healing amount')
        timing = check_rush(data,sides)
        timing['phases'].insert(-3,[2.0,'三颗心'])
        timing['setup_moves'] = [setup['selected']]
        timing['note'] = (f'上回合已施放嗜血。本段以受伤状态开始，使用蓄力一击后生命从 {before[0]} 恢复至 {after[0]}。'
                          '网页仍显示嗜血演示，以接触时刻对齐。')
        return timing
    rig = json.loads((runtime/'assets/rigs/spartan_lifesteal.json').read_text('utf8'))
    # At full extension, both fists meet or one reaches the target's near edge.
    hand = rig['hands'][93][0]
    gap = frames[31]['positions'][1][0]-frames[31]['positions'][0][0]
    check(abs(gap-(hand*2 if len(sides)==2 else hand+15*1.6))<.02,
          f'Lifesteal must use the animated hand reach, got gap {gap:.2f}')
    for side in sides:
        check('吸血' in data['prepared'][side]['buffs'] and '吸血' in data['post_reset'][side]['buffs']
              and all(frames[t]['poses'][side][1]=='LifestealWeb' for t in (10,22,31,45))
              and frames[0]['positions'][side]==frames[53]['positions'][side],
              'Missing lifesteal action, return or retained buff')
    check(all(f['hp']==frames[0]['hp'] and all(p[1]!='Hurt' for p in f['poses']) for f in frames),
          'Lifesteal setup must not fake a hit or early recovery')
    return {}


def check_lifesteal_aura(full, clean):
    from PIL import Image, ImageChops
    # At 0.70s the only source layer on the caster is aura. Its 8 x 6
    # atlas has 272 x 184 cells, drawn at width 148 in the 1.6x world plane.
    # Reading it as 8 x 4 used to display two vertically separated cores.
    with Image.open(full) as a, Image.open(clean) as b:
        check(a.size==b.size==(1280,720), 'Unexpected aura viewport')
        region = (0,220,640,620)
        delta = ImageChops.difference(a.crop(region).convert('RGB'), b.crop(region).convert('RGB'))
    bounds = delta.point(lambda v:255 if v>24 else 0).getbbox()
    check(bounds and bounds[3]-bounds[1]<=ceil(148*1.6*184/272)+2,
          f'Missing or vertically duplicated aura: {bounds}')


def check_counter_direction(before, flash, contact, side=0):
    # Compare the 1.60s PNG with the 1.50s shield below it. Mirror only
    # the horizontal sampling direction, preserving the measured contact.
    from PIL import Image
    x0,y0 = map(round,contact)
    with Image.open(before) as a, Image.open(flash) as b:
        first,second = a.convert('RGB'),b.convert('RGB')
    unit = first.width/1280
    def longest(cx,cy,sign):
        run = best = 0
        for offset in range(round(14*unit), round(45*unit)):
            x = cx+sign*offset
            for y in range(cy-1,cy+round(12*unit)):
                r,g,b = second.getpixel((x,y))
                if r>205 and g>162 and r-b>50 and g-b>26 and r-first.getpixel((x,y))[0]>16:
                    run += 1
                    best = max(best,run)
                    break
            else:
                run = 0
        return best
    forward = 1 if side==0 else -1
    # A few pixels of shift at the tip must not make an unrelated glint pass.
    for cx in range(x0-4,x0+5):
        for cy in range(y0-3,y0+4):
            back,front = longest(cx,cy,-forward),longest(cx,cy,forward)
            check(front>=5*unit and front>back, f'Counterstrike gold ray faces wrong actor: {cx=} {cy=} {back=} {front=}')


def retained_setup(data, side):
    setup = [turn['selected'] for turn in data['setup_turns']]
    check(setup==[[k,'003'] if side==0 else ['003',k] for k in ('030','002','002','002')]
          and all(not t['events'] and len(t['prepared'][side]['shields'])==i
                  and '护盾保留' in t['prepared'][side]['buffs'] for i,t in enumerate(data['setup_turns']))
          and data['before'][side]['shields']==data['setup_turns'][-1]['prepared'][side]['shields'],
          'Missing retained shield rounds')
    return setup


def spike_counter(data, folder, side):
    setup = retained_setup(data,side)
    attacker = 1-side
    frames = data['frames']
    event, = data['events']
    before = [actor['hp'] for actor in data['prepared']]
    after = [actor['hp'] for actor in event['after']]
    check(len(data['prepared'][side]['shields'])==3 and len(event['after'][side]['shields'])==1
          and event['source']==attacker and event['target']==side and event['hit'] and event['source_mode']=='block'
          and event['delay']==0 and event['_native_contact']==1.54
          and event['feedback']==[dict(kind='counter',side=attacker,unit=-1,amount=1)]
          and after[side]==before[side] and after[attacker]==before[attacker]-1, 'Incorrect spike retaliation or shield setup')
    for f in frames:
        early = f['time']<1.54
        # The 60 Hz clock can serialize 1.799999999999998 as 1.8.
        hurt = f['poses'][attacker][1]=='Hurt'
        reaction = 0 <= f['time']-event['_native_contact'] < .26
        check(f['hp']==(before if early else after) and f['shield_slots'][side]==(3 if early else 1)
              and f['shield_slots'][attacker]==0
              and (hurt==reaction or abs(f['time']-1.8)<1e-9)
              and f['poses'][side][1]!='Hurt', f'Incorrect retaliation recipient or timing: {f["image"]}')
    check_counter_direction(folder/frames[30]['image'], folder/frames[32]['image'], event['_native_screen'],side)
    return {'setup_moves':setup, 'source_mode':'hit','source_target':680,
            'note':'先用盾墙，再连续格挡三回合。对方出拳后，己方保留一层盾，对方受到 1 点反伤。',
            'phases':[[.45,'举盾'],[.7,'尖刺成形'],[1.5,'靠近'],[1.55,'反伤'],[1.6,'击中'],[2.65,'归位'],[4,'保留一盾']]}


def check_wall_floor(folder, frames, side):
    # Front view only. This strip immediately below the second/third shields
    # is empty in the 0.40s frame. Neither the rising art nor its dust may leak.
    from PIL import Image, ImageChops
    def strip(index):
        with Image.open(folder/frames[index]['image']) as im:
            check(im.size==(1280,720),'Expected full battle viewport for wall floor check')
            region=(445,546,647,572) if side==0 else (1280-647,546,1280-445,572)
            return im.crop(region).convert('RGB')
    before = strip(8)
    for index in range(12,24):
        diff = ImageChops.difference(before,strip(index))
        check(max(ch[1] for ch in diff.getextrema())<=16, f'Shield wall leaks below floor: {frames[index]["image"]}')


def wall_case(data, folder, sides, suffix):
    frames = data['frames']
    retained = suffix in WALL_VIEWS
    side = sides[0]
    setup = retained_setup(data,side) if retained else []
    count = 3 if retained else 0
    for i in sides:
        check('护盾保留' in data['prepared'][i]['buffs'] and '护盾保留' in data['post_reset'][i]['buffs']
              and data['before'][i]['shields']==data['prepared'][i]['shields']
              and len(data['prepared'][i]['shields'])==count
              and all(frames[n]['poses'][i][1]=='GuardWeb' for n in (10,16,26,43)),
              'Wall setup must only unfold actual shields')
    check(all(f['hp']==frames[0]['hp'] for f in frames),'Unexpected wall damage')
    if not retained:
        check(not data['setup_turns'] and all(f['shield_slots']==[0,0] for f in frames),
              'Fresh wall cast must not create shields')
        return {'phases':[[.45,'举盾'],[1,'保持架势'],[4,'回到选招']],
                'note':'本场从零盾开始，没有来箭。'}
    check_wall_floor(folder,frames,side)
    phases = [[.45,'第一面'],[.6,'第二面'],[.75,'第三面'],[1.05,'三盾展开']]
    if not suffix.endswith('-arrows'):
        check(all(f['shield_slots'][side]==3 for f in frames),'Retained shields lost without a hit')
        return {'setup_moves':setup,'phases':phases+[[4,'保留三盾']],
                'note':'已用盾墙并连续格挡三回合，对方本回合蓄气。'}
    event, = data['events']
    contact = event['_native_contact']
    check(event['source']==1-side and event['target']==side and event['hit']
          and data['source_mode']==event['source_mode']=='block' and event['delay']==0
          and event['shot_release']==data['shot_release']==1.2 and 1.2<contact<1.4
          and len(event['after'][side]['shields'])==2
          and all(f['shield_slots'][side]==(3 if f['time']+1e-5<contact else 2) for f in frames),
          'Missing outer shield interception or shield lost before contact')
    source = json.loads(WALL.read_text('utf8'))['sourceEvents']
    actual = {'release':event['shot_release'],'contact':contact}
    anchors = [[0,0],[.75,.75]]
    for key,label in [('release','来箭'),('contact','挡箭')]:
        at = ceil(actual[key]*FPS)/FPS
        phases.append([at,label])
        anchors.append([at,ceil(source[key]*30)/30])
    # The webpage has one mode ("hit" on the shield). The actual 012
    # attacker reports "block" for the same interaction.
    return {'source_target':680,'source_mode':'hit','source_events':source,'native_events':actual,
            'event_map':anchors+[[4,4]],'setup_moves':setup,'phases':phases+[[4,'保留两盾']],
            'note':'按离弦和外层盾挡箭时刻同步。实机消耗一面盾，剩下两面。'}


def trap_case(data, sides, suffix):
    frames = data['frames']
    triggered = suffix in TRAP_VIEWS
    for i in sides:
        check('陷阱' in data['prepared'][i]['buffs'] and ('陷阱' in data['post_reset'][i]['buffs'])!=triggered
              and all(frames[n]['poses'][i][1]=='TrapWeb' for n in (9,17,31,43)),
              'Incorrect trap buff, pose or consumption')
    phases = [[.3,'起势'],[.5,'布设'],[.8,'展开']]
    if not triggered:
        check(all(f['hp']==frames[0]['hp'] and all(p[1]!='Hurt' for p in f['poses']) for f in frames),
              'Unexpected damage without a trigger')
        return {'source_mode':'miss','phases':phases+[[2.65,'隐藏'],[4,'保留陷阱']],
                'note':'网页显示对方躲避，实机无人冲入陷阱。'}
    event, = data['events']
    side = sides[0]
    attacker = 1-side
    before = [s['hp'] for s in data['prepared']]
    after = [s['hp'] for s in event['after']]
    check(event['source']==attacker and event['target']==side and not event['hit']
          and event['source_mode']=='miss' and data['source_mode']=='hit'
          and event['delay']==0 and event['_native_contact']==1.54
          and event['feedback']==[dict(kind='trap',side=attacker,unit=-1,amount=2)]
          and after[side]==before[side] and after[attacker]==before[attacker]-2
          and '陷阱' not in event['after'][side]['buffs'], 'Wrong trap trigger or target')
    gap = frames[31]['positions'][1][0]-frames[31]['positions'][0][0]
    check(abs(gap-(84+72)*1.6)<.02,'Attacker did not stop at the trap')
    for f in frames:
        hurt = f['poses'][attacker][1]=='Hurt'
        check(f['hp']==(before if f['time']<1.54 else after) and f['poses'][side][1]!='Hurt'
              and (hurt==(1.54<=f['time']<1.8) or abs(f['time']-1.8)<1e-9),
              f'Unexpected trap reaction: {f["image"]}')
    return {'source_mode':'hit','phases':phases+[[1.55,'触发'],[1.6,'击中'],[2.35,'回落'],[4,'陷阱消耗']],
            'note':'陷阱触发，来袭者的蓄力一击落空并受到 2 点伤害。'}


def check_spike_pixels(image, side, unit):
    # warrior.js fills three triangles in #c1e5e8, k*56*.23 apart.
    # Read the opaque interiors after the ward fades.
    from PIL import Image, ImageChops
    with Image.open(image) as frame:
        w,h = frame.size
        shot = frame.crop((side*w//2,h//3,(side+1)*w//2,h)).convert('RGB')
    delta = ImageChops.difference(shot,Image.new('RGB',shot.size,'#c1e5e8'))
    r,g,b = delta.split()
    # The rendered court gives #c1e6f5 in the flat interiors (blue +13).
    # Keep a one-level rounding margin and require all three separate rows.
    mask = ImageChops.lighter(ImageChops.lighter(r,g),b).point(lambda v: 255 if v<=14 else 0)
    rows = mask.getprojection()[1]
    starts = [i for i,flag in enumerate(rows) if flag and (i==0 or not rows[i-1])]
    ends = [i for i,flag in enumerate(rows) if flag and (i+1==len(rows) or not rows[i+1])]
    centers = [(a+b)*.5 for a,b in zip(starts,ends) if b-a+1>3*unit]
    check(len(centers)==3 and all(abs(b-a-56*.23*unit)<=2*unit for a,b in zip(centers,centers[1:])),
          f'Missing or misplaced shield spikes: {image.name}, side {side}, rows {centers}')


def check_shield_layers(root, skill):
    # warrior.js gates the ward on held (t > .42) even though its atlas
    # starts at .39. Compare only the caster half, before lossy encoding.
    from PIL import Image, ImageChops
    samples = [(8,False), (9,True), (11,True), (14,True), (21,False)]
    if skill == '010':
        samples.extend([(31,True), (41,False)])
    if skill == '023':
        # warrior.js ends the ward at .92 and starts foot dust at 1.00.
        samples.insert(-1, (19,False))
    ward_bottom = 0
    for tick, visible in samples:
        def caster(name):
            with Image.open(root/('native'+name)/f'{name}-{tick:04}.png') as frame:
                return frame.crop((0,0,frame.width//2,frame.height)).convert('RGB')
        delta = ImageChops.difference(caster(skill),caster(skill+'-clean'))
        if skill=='023' and tick==21:
            dust = delta.point(lambda v:255 if v>16 else 0).getbbox()
            check(dust and dust[1]>ward_bottom, 'Missing foot dust or lingering shield glow at 1.05s')
            continue
        check((max(high for low,high in delta.getextrema()) > 16) == visible,
              f'Unexpected {skill} shield glow at {tick/FPS:.2f}s')
        if tick==14:
            ward_bottom = delta.point(lambda v:255 if v>16 else 0).getbbox()[3]
        if tick not in (11,14):
            continue
        # At .55 and .70 the original sheet has a bright horizontal and
        # vertical span respectively. Convert with the same scale as the
        # shield, not the 1.6 used for projectiles and stage positions.
        rig = {'010':'potion','013':'guard','020':'guard','023':'shield_melee'}[skill]
        bank = json.loads((PROJECT/f'assets/rigs/spartan_{rig}.json').read_text('utf8'))
        cell = int((tick/FPS-.39)/.53*34)
        x,y = cell%8*148,cell//8*104
        with Image.open(POTION/'ward.webp') as sheet:
            mask = sheet.crop((x,y,x+148,y+104)).getchannel('A').point(lambda v:255 if v>=64 else 0)
        axis = 0 if tick==11 else 1
        source = mask.getbbox()
        edges = delta.convert('L').point(lambda v:255 if v>16 else 0).getbbox()
        target = (source[axis+2]-source[axis])*100/148*384/155*bank['source_scale']
        check(edges and .96*target <= edges[axis+2]-edges[axis] <= 1.10*target,
              f'Ward span does not match shield scale at {tick/FPS:.2f}s: {edges}, expected ~{target:.1f}')


def check_dig_curve(data, side):
    # Keep the source easing and phase boundaries, normalizing only the
    # travel distance to the costume's skinned height (including the plume).
    def ramp(t, start, end):
        u = max(0, min(1, (t-start)/(end-start)))
        return u*u*(3-2*u)
    frames = data['frames']
    home = frames[0]['positions'][side][1]
    depth = frames[22]['positions'][side][1]-home
    check(data['duration']==4 and data['prepared'][side]['location']=='2' and depth>0
          and all(frames[i]['poses'][side][1]=='DigWeb' for i in (8,22,35,44)),
          f'Missing dig descent or pose on side {side}')
    for frame in frames:
        t = frame['time']
        expected = home + depth*ramp(t,.6,1.1)*(1-ramp(t,1.8,2.48))
        check(abs(frame['positions'][side][1]-expected)<.01, f'Wrong dig height at {t}s on side {side}')


def check_dig_layers(full, clean):
    from PIL import Image, ImageChops
    # The original 011 canvas shows only the pit at full descent, including
    # after the pose changes to dig-recover. The taller plume used to stick
    # out. Check the fighter region above the floor, excluding the HUD.
    def caster(folder, tick):
        name = '011' if folder == full else '011-clean'
        with Image.open(folder/f'{name}-{tick:04}.png') as frame:
            return frame.convert('RGB').crop((0, 430, 640, 620))
    for tick in (22, 35, 36):
        frame = caster(full, tick)
        red = sum(r>=155 and g<35 and b<65 for r,g,b in frame.crop((200,20,490,120)).getdata())
        check(red<10, f'Exposed plume at full descent {tick/FPS:.2f}s ({red} pixels)')
        # A below-ground body once cast a full human shadow left of the pit.
        # This strip contains ~198 dark tile seams vs >1000 with that shadow.
        dark = sum(g<110 for r,g,b in frame.crop((20,105,215,174)).getdata())
        check(dark<400, f'Underground shadow at {tick/FPS:.2f}s ({dark} dark pixels)')
    # In the frontal 1280x720 capture the source pit spans roughly 180x35.
    # Scaling world rows instead of local columns collapsed it to a sliver.
    for tick in (8, 22, 35, 53):
        diff = ImageChops.difference(caster(full,tick),caster(clean,tick)).convert('L')
        box = diff.point(lambda v: 255 if v>16 else 0).getbbox()
        if tick in (22,35):
            check(box and box[2]-box[0]>=140 and box[3]-box[1]>=25,
                  f'Missing or flattened dig pit at {tick/FPS:.2f}s: {box}')
        else:
            check(not box, f'Unexpected dig layer at {tick/FPS:.2f}s: {box}')


def check_summon_layers(skill, folder, frames, suffix):
    """Compare visible overlap zones on the standard battle camera."""
    from PIL import Image
    import numpy as np

    def channels(i):
        with Image.open(folder / frames[i]['image']) as frame:
            rgb = np.asarray(frame.convert('RGB').resize((1280, 720)), dtype=np.int16)
        if suffix.startswith('-mirror'):
            rgb = rgb[:, ::-1]
        return rgb.transpose(2, 0, 1)

    if skill == '131':
        r, g, b = channels(25)
        red = (r > 90) & (r > g*2) & (r > b*1.8)
        green = (g > 50) & (g > r*1.7) & (g > b*1.4)
        blue = (b>70)&(b>r*1.7)&(b>g*1.3)
        if suffix == '-both':
            for mask,cx,minimum in ((blue,487,1500),(green,545,1400),(red,604,1900)):
                left,right=(mask[370:546,x-22:x+22].sum() for x in (cx,1280-cx))
                check(min(left,right)>minimum and min(left,right)>.83*max(left,right),
                      f'Missing paired gate at {cx}')
            check((r[335:525,634:646]<80).mean()<.1, 'No gap between opposing roofs')
        else:
            for mask,cx in ((blue,440),(green,550),(red,662)):
                check(mask[315:535,cx-46:cx+46].sum()>3500, f'Missing side-view gate at {cx}')
            # Normalized to left-side caster. The inner blue wall must leave
            # a full strip of visible ground between the fighter and the gate.
            check(blue[310:520,352:390].sum()<200,'Inner gate touches defender')
            r,g,b=channels(10)
            check(((b>70)&(b>r*1.7)&(b>g*1.3))[380:550,420:550].sum()>1500
                  and ((g>50)&(g>r*1.7)&(g>b*1.4))[300:520,460:765].sum()<150,
                  'Expected blue gate before green and red')
            r,g,b=channels(20)
            gold=(r>145)&(r>g*1.14)&(g>85)&(g>1.5*b)
            for cx in (709,762):
                check(gold[391:430,cx-16:cx+16].sum()>65,'Red gate face occluded in low-angle cut')
            check(((g>50)&(g>r*1.7)&(g>b*1.4))[310:510,528:596].sum()>3400 and
                  ((b>70)&(b>r*1.7)&(b>g*1.3))[310:510,446:528].sum()>5000,'Rear gates not visible behind red')
            if suffix.endswith(('-orb','-arrows')):
                r,g,b=channels(28)
                check(((r>155)&(r>g*1.3)&(g>65)&(g>b*1.5))[300:515,610:760].sum()>7500, 'Missing impact flash')
        return

    if suffix=='-both':
        r,g,b=channels(36)
        dark=(r<55)&(g<52)&(b>r+10)&(b<94)
        check(dark[338:404,635:645].mean()<.04 and
              all(dark[325:399,x:x+80].mean()>.92 for x in (465,735)),
              'Two charging spheres merged before release')
        return

    # Project the coloured flecks toward and away from the disc in adjacent
    # frames. Exclude the shell boundary and large bright comet effects.
    previous = None
    inward = 0
    for frame in range(11,37):
        r,g,b = channels(frame)[:,180:580,320:720]
        beads = ((b>76)&(b>r+42)&(g>b*.48)&(g<b*.85)) | ((r>49)&(r<122)&(g<37)&(b<45))
        y,x = np.ogrid[:400,:400]
        beads &= (x>85)&(x<320)&(y>25)&(y<378)
        if previous is not None:
            y,x = np.where(previous)
            scores=[]
            for sign in (-1,1):
                matched=np.zeros(x.shape,bool)
                for fraction in (.08,.13,.19,.25):
                    dx=np.rint(sign*fraction*(x-204)).astype(int).clip(-22,22)
                    dy=np.rint(sign*fraction*(y-198)).astype(int).clip(-22,22)
                    matched |= beads[y+dy,x+dx]
                scores.append(matched.sum())
            inward += 50<len(x)<950 and scores[0]>max(12,scores[1]*1.25)
        previous=beads
    check(inward>=20, f'Expected subtle radial inflow: {inward}/25')

    # Charge.mp4 frames 0/18/25. The observed diameters are approximately
    # 150/260/320 pixels in the 640px reference. Match the mouth, not its zoom.
    for frame,cx,cy,radius in [(11,501,388,74),(29,533,375,129),(36,549,369,157)]:
        r,g,b = channels(frame)
        disk=(r<55)&(g<52)&(b>r+10)&(b<94)
        y,x=np.ogrid[:720,:1280]
        distance=(x-cx)**2+(y-cy)**2
        inner=distance<(radius-9)**2
        ring=(distance>(radius+10)**2)&(distance<(radius+21)**2)&(x>cx)
        check(disk[inner].mean()>.88 and disk[ring].mean()<.36,
              f'Wrong dark ball radius at {frame}')
        check(all(abs(np.median(channel[inner])-target)<11 for channel,target in zip((r,g,b),(28,26,49))),
              f'Wrong charge palette at {frame}')
        if frame==11:continue
        gold=(r>205)&(g>105)&(r>b+45)
        check(gold[345:510,170:292].sum()>13000, 'Missing lower mantle around caster')
        check(gold[344:368,328:364].mean()>.8 and gold[395:414,373:391].mean()>.75
              and g[344:368,328:364].mean()>g[314:330,323:350].mean()+15,
              'Caster must remain legible under the golden veil')
        if frame==29:
            check(((r>48)&(g<35)&(b<45)&inner).sum()>12 and
                  ((b>76)&(r<80)&(b>r+42)&inner).sum()>20,'Missing surface inflow')
    check(gold[478:542,413:502].sum()>1300,'Missing lower jaw at compression')


def check_v7_flame(folder, frames, sides):
    """The old low-volume pass had an iris but no overhead core or residual fire."""
    from PIL import Image
    import numpy as np
    for i in (20,24,33,53,63,78):
        rgb=np.asarray(Image.open(folder/frames[i]['image']).convert('RGB'),dtype=np.int16)
        for caster in sides:
            r,g,b=(rgb if caster==0 else rgb[:,::-1]).transpose(2,0,1)
            soot=(r<50)&(g<34)&(b<42)
            high=soot[110:280,790:1130].sum()
            core=((r>44)&(g<18)&(b<24))[100:380,820:1090].sum()
            foot=soot[482:570,740:1200].sum()
            if i==20: check(high>20000, 'V7 plume never rose above the victim')
            if i==24: check(g[210:390,540:740].mean()>250 and high>2500,'Missing ignition flash or washed out column')
            if i==33: check(core>18000 and high>9000 and foot>24000,'Missing black mantle or crimson streaks')
            if i==53: check(3000<core<16500 and foot>24000,'Column did not narrow on release')
            if i==63: check(core<600 and foot>18000,'Wrong burn-out or missing embers')
            if i==78: check(foot<6000,'Residue still obscures the arena')


def check_eye_insert(path, sides):
    # Frontal 1280x720 at 0.80s (cast #12). Normalize both directions.
    # A clipped quad, an oversized seal and a forehead flare all used to pass.
    from PIL import Image
    import numpy as np
    rgb = np.asarray(Image.open(path).convert('RGB'), dtype=np.int16)
    for caster in sides:
        r,g,b=(rgb if caster==0 else rgb[:,::-1]).transpose(2,0,1)
        red=(r>120)&(g<60)&(b<75)
        if len(sides)==1:
            y,x=np.where(red[330:390,300:421])
            # At x=340, the unobscured white face runs from 342 to 380.
            check(32<len(x)<160 and 18<np.ptp(x)<50 and 335<x.mean()+300<347
                  and .16<(y.mean()+330-342)/38<.39 and red[315:342,311:370].sum()<8,
                  f'Flare outside the upper exposed face: {path.name}')
        y,x=np.where(red[150:535,770:1160])
        check(len(x)>0 and 292<=np.ptp(x)<=328 and 292<=np.ptp(y)<=328
              and abs((int(x.min())+int(x.max()))/2+770-965)<10
              and abs((int(y.min())+int(y.max()))/2+150-365)<10,
              f'Wrong eye scale or center: {path.name}')
        check(145<r[356:373,957:973].mean()<215 and
              min(red[215:516,811:935].sum(),red[215:516,995:1119].sum())>10000,
              f'Missing full pigmented eye insert: {path.name}')


def check_spirit_face(path):
    # Frontal 1280x720, 1.70s. The glow quad used to fight for depth with
    # the neutral face plane, alternating cyan and neutral scanlines.
    from PIL import Image
    with Image.open(path) as im:
        check(im.size==(1280,720),'Unexpected spirit camera dimensions')
        face=im.convert('RGB').crop((374,414,399,429))
        # Reframing for the full charge changes both the face and top edge.
        # Validate the blue sphere below the HUD as well as the face itself.
        import numpy as np
        rgb=np.asarray(im.convert('RGB'),dtype=np.int16)
        cyan_mask=(rgb[:,:,2]-rgb[:,:,0]>52)&(rgb[:,:,1]>160)
        check(cyan_mask[100:244,251:534].sum()>7500 and cyan_mask[82:108,251:534].sum()<450,
              'Spirit sphere missing or clipped under the HUD')
        cyan=[max(b-r for r,_,b in face.crop((0,y,face.width,y+1)).getdata()) for y in range(face.height)]
        check(sum(abs(a-b)>28 for a,b in zip(cyan,cyan[1:]))<4,
              'Spirit glow overlaps the caster face plane at 1.70s')


def check_sunlight_front(path):
    # The old foreground quad intersected the floor at y=548/720, cutting
    # the contact flash off across the entire width of frontal captures.
    from PIL import Image
    with Image.open(path) as image:
        width, height = image.size
        luma = image.convert('L').tobytes()
    def jumps(y):
        offset = y * width
        return sum(abs(a-b)>80 for a,b in zip(luma[offset-width:offset], luma[offset:offset+width]))
    peak, row = max((jumps(y),y) for y in range(2*height//3, 5*height//6))
    check(peak < width/2, f'Sunlight flash cut off at row {row} ({peak}/{width} pixels): {path}')


def remaining_timing(data,sides,suffix):
    skill=data['id']
    loss=suffix.endswith('-loss')
    snapshots=data['native_visuals']
    check(data['presentation_profile']=='web_remaining_candidate' and data['lead']==0 and
          [(v['source'],v['id']) for v in snapshots]==([] if loss else [(side,skill) for side in sides]),
          'Wrong remaining candidate profile')
    has_attack=suffix not in ('-both','-empty')
    check(len(data['events'])==int(has_attack),'Wrong count of incoming attacks')
    timing={'presentation_profile':data['presentation_profile'],'native_visuals':snapshots}
    if not has_attack:
        timing.update(source_mode='miss' if skill=='133' else 'hit',
                      phases=[[.4,'起势'],[.9,'对照'],[1.6,'动作'],[data['duration'],'复位']],
                      profile_note='本场没有来袭。原网页保留演示飞行物，实机没有虚构攻击。')
        if skill=='110':check(all(v['vanish'] is None for v in snapshots),'Unprompted disappearance')
        return timing
    event,=data['events']
    release=data['shot_release']
    hit=event['_ranged_contact' if suffix=='-orb' else '_native_contact']
    check(0<release<hit and event['source']==1-sides[0],'Wrong incoming strike')
    if loss:
        setup,=data['setup_turns']
        check(setup['selected'][sides[0]]=='133' and event['target_unit']>=0 and event['hit'] and
              data['frames'][0]['clones'][sides[0]]['count']==2 and
              data['frames'][-1]['clones'][sides[0]]['count']==1,'Expected real clone loss')
        timing.update(event_map=[[0,1.94],[release,2.12],[hit,2.7],[data['duration'],2.7+data['duration']-hit]],
                      phases=[[0,'上回合已分身'],[release,'发射'],[ceil(hit*FPS)/FPS,'接触'],[hit+.3,'消散'],[data['duration'],'复位']],
                      profile_note='上一回合施放影分身。本回合选蓄气，对方十字弩实际击中分身，原网页从成阵后 1.94 秒起对照。')
    elif skill=='110':
        vanish=snapshots[0]['vanish']
        check(not event['hit'] and abs(vanish-hit+.04)<1e-5 and release<vanish,'Wrong substitution timing')
        web_hit=.52+(680-42-270-18)/900
        timing.update(event_map=[[0,0],[release,.52],[vanish,web_hit-.04],[hit,web_hit],
                                 [data['duration'],web_hit+data['duration']-hit]],
                      phases=[[release,'发射'],[vanish,'消失'],[hit,'命中替身木'],[vanish+.3,'身后重现'],
                              [vanish+.7,'落稳'],[data['duration'],'复位']])
    else:
        check(event['kind']=='reflect' and release<event['_native_intercept']<hit and event['target']==event['source'],
              'Missing original rule reflection')
        timing.update(phases=[[.3,'蓄势'],[.65,'起烟'],[1.1,'成阵'],[event['_native_intercept'],'反射'],
                              [hit,'命中射手'],[2.7,'网页示意消失'],[4,'复位']])
    return timing


def capture_folder(root, skill, suffix):
    # The common launcher records roster flags in its folder name. Only the
    # driver's exact JSON stem identifies a scene; reject duplicate exports.
    name = skill + suffix
    if skill in WEB_COMMON or skill in EXTRA_SCENES:
        records = list(root.glob(f'native{skill}*/{name}.json'))
        check(len(records)<=1, f'Duplicate captures for {name}: {records}')
        if records:
            return records[0].parent
    return root / ('native'+name)


def package_case(root, skill, suffix, label, runtime=PROJECT):
    name = skill + suffix
    folder = capture_folder(root, skill, suffix)
    record = folder / (name + '.json')
    log = folder.with_suffix('.log').read_text('utf8')
    check(f'NATIVE_SKILL_OK {name} ' in log and f'NATIVE_REPEAT_SEEK_CANCEL_OK {name}' in log
          and 'ERROR:' not in log and 'FATAL:' not in log, f'Capture not verified: {name}')
    data = json.loads(record.read_text('utf8'))
    if runtime != PROJECT:
        if 'capture_snapshot' in data:
            stamp = data['capture_snapshot']
            check(Path(stamp['root']).samefile(runtime) and stamp['sha256']==sha(runtime/'capture-snapshot.json'),
                  f'Mismatched capture snapshot: {name}')
        for path, digest in data['sources'].items():
            check(sha(runtime/path)==digest, f'Capture fingerprint differs from snapshot: {path}')
    sides = [1] if suffix.startswith('-mirror') else [0, 1] if suffix == '-both' else [0]
    opponent = {'-guard':'010', '-evade':'001', '-dig':'011', '-counter':'021',
                '-trigger':'021','-retained-arrows':'012'}.get(suffix.removeprefix('-mirror').removesuffix('-wallshot'),'003')
    if skill=='003' or suffix=='-block':
        opponent = '002'
    if skill in ('001','002','013','110','133') and suffix != '-both':
        opponent = '012'
    opponent={'-heavy':'021','-empty':'003','-orb':'113'}.get(suffix,opponent)
    if skill=='131':
        if suffix.endswith('-orb'):opponent='113'
        if suffix=='-arrows':opponent='012'
    expected = [skill if i in sides else opponent for i in range(2)]
    if skill=='133' and suffix.endswith('-loss'):
        expected[sides[0]]='003'
    if skill=='022' and suffix=='-drain':
        expected = ['021','003']
    if skill=='041':
        if suffix in WALLSHOT_VIEWS:
            expected[sides[0]] = '012'
        else:
            check(f'NATIVE_RETAINED_WALL_NEXT_BOW_SEEK_CANCEL_OK {name}' in log, 'Missing subsequent wallshot seek check')
    effective = ['031', '031'] if skill == '031' else expected
    check(data['id'] == skill and data['selected'] == expected and data['effective'] == effective,
          f'Unexpected selection: {name}')
    events = [event for event in data['events'] if '_native_contact' in event]
    if skill in ('110','133'):
        check(len(events)==int(opponent=='012'),'Wrong remaining arrow ownership')
    elif skill=='120' and opponent=='021':
        check(len(events)==2 and sorted(e['source'] for e in events)==[0,1],'Expected both attack events')
    elif skill in ('001','002','003'):
        check(len(events)==len(data['events'])==(2-len(sides) if skill!='003' else 0),f'Unexpected common events: {name}')
    elif skill == '013':
        check(len(events)==2-len(sides), 'Incorrect reflected attack count')
    elif skill=='131':
        incoming=opponent in ('012','113')
        check(data['native_visuals']==[{'source':i,'id':'131','duration':2.5} for i in sides]
              and len(data['events'])==int(incoming) and len(events)==int(opponent=='012')
              and data['native_hits']==([[]] if opponent=='012' else []), f'Invalid gate tracks: {name}')
        if incoming:
            event=data['events'][0]
            defender=sides[0]
            start,end=data['prepared'][defender],event['after'][defender]
            check('RASHOMON_IMPACT_OK' in log and event['target']==defender and event['hit']
                  and abs(event['_gate_contact']-1.38)<.001 and event['_gate_contact']==event.get('_native_contact',event.get('_ranged_contact'))
                  and (start['door'],end['door'])==(6,4) and start['hp']==end['hp']
                  and all(f['hp'][defender]==start['hp'] for f in data['frames']), f'Invalid absorption: {name}')
    elif (skill in ('011','020','030','032','033','042','122','141') or (skill=='022' and suffix!='-drain')
          or (skill=='041' and suffix not in WALLSHOT_VIEWS)):
        expected_visuals = [{'source': side, 'id': skill, 'duration': data['duration']} for side in sides]
        incoming = int(opponent in ('012','021'))
        check(len(events)==len(data['events'])==incoming and data['native_hits'] == [[]]*incoming
              and data.get('native_visuals') == expected_visuals,
              f'Missing or unexpected passive track: {name}')
        if skill in ('020','022','030','032','042','141'):
            check(data['native_scene_count']==len(sides)+incoming and data['duration']==4
                  and data['lead']==0, f'Incorrect native scene count or timing: {name}')
    else:
        owners = [0, 1] if skill == '031' or opponent == '010' else sides
        check(sorted(event['source'] for event in events) == owners, f'Missing or duplicate native event: {name}')
    for event in events:
        check('_ranged_contact' not in event and not event.get('_melee_managed', False),
              f'Duplicate native event ownership: {name} side {event["source"]}')
    timing = sokidan_timing(data) if skill == '112' else {}
    costume = SKILLS[skill]['costume']
    if skill in ('110','133'):
        timing=remaining_timing(data,sides,suffix)
    if skill in WEB_COMMON:
        costume = suffix[1:] if suffix in COMMON_VIEWS else costume
        timing = common_profile(data)
        check([t['selected'] for t in data['setup_turns']]==([['110','003']] if suffix=='-ninja' else []),
              f'Incorrect common setup: {name}')
        timing['outfit'] = costume
    if skill=='001':
        check(all(not event['hit'] and event['target'] in sides for event in events),'Expected a real missed arrow')
        heights=json.loads((JUMP_WEB/'source.json').read_text('utf8'))['heights']
        for side in sides:
            frames=data['frames']
            y=frames[0]['positions'][side][1]
            scale=next(v['source_factor'] for v in data['native_visuals'] if v['source']==side and v['id']=='001')
            check(scale>0 and all(f['poses'][side][1]=='CommonJumpWeb' and
                  abs(y-f['positions'][side][1]-heights[i*3]*scale)<.001
                  for i,f in enumerate(frames[:-1])), 'Actual jump is not the source parabola')
        if suffix=='-both':timing['note']='双方都选跳跃，实机没有来箭。'
    if skill=='002':
        timing.update(common_guard_case(data,sides))
        if events and suffix!='-oblique':
            check_guard_contact(folder,data['frames'],events[0])
    if skill=='000':
        shots = [e for e in events if e['source'] in sides]
        check(len(shots)==len(sides) and all(e['kind']=='attack' and e['_native_contact']==1.34
              and e['delay']==0 and e['source_mode']==data['source_mode'] for e in shots),
              f'Unexpected sword contact: {name}')
        for side in sides:
            check(all(data['frames'][i]['poses'][side][1]=='CommonSwordWeb' for i in (0,10,15,26,27,35,41)),
                  f'Missing sword poses: {name}')
        timing.update(source_mode=data['source_mode'], source_target=680)
        mode={'-block':'block','-dig':'miss'}.get(suffix,'hit')
        check(data['source_mode']==mode and all(e['hit']==(mode!='miss') for e in shots),
              f'Incorrect common sword response: {name}')
        if len(sides)==2:
            timing['note']='网页展示单边剑击，实机双方同时出剑。'
        elif opponent=='011':
            timing['note']='实机对手使用挖地避开挥斩，网页用跳跃演示落空。'
        elif opponent=='003':
            timing['note']='网页对手待机，实机对手蓄气。受击后气焰随之消散。'
    if skill=='003':
        topology = costume
        rig = json.loads((runtime/f'assets/rigs/{topology}_charge_web.json').read_text('utf8'))
        if costume=='martial':
            idle=json.loads((runtime/'assets/rigs/martial_idle.json').read_text('utf8'))
            for slot in ('7','12'):
                check(any(bone==5 and w>0 for row in rig['cloth_weights'][slot] for bone,x,y,w in row),
                      'Martial sleeve lost torso seam binding')
            check(all(order==idle['orders'][0] for cel,order in zip(rig['reference_frames'],rig['orders']) if cel in (3,4)),
                  'Charge retained crossed-arm layers after the downbeat')
        for side in sides:
            check(abs(data['gain_times'][side]-2/3)<1e-6, f'Incorrect charge gain time: {name}')
            check_charge_pose(data['frames'],side,rig['source_cels'],costume)
            if suffix not in ('-clean','-oblique'):
                check_charge_layers(folder,data['frames'],side)
        if data['duration']>3.1:
            timing['phases'] = SKILLS[skill]['phases']+[[data['duration'],'复位']]
    if skill == '010':
        check(len(events)==len(data['events']), 'Unexpected opponent action in potion demo')
        check_potion(data, events)
    if skill == '011':
        for side in sides:
            check_dig_curve(data, side)
    if skill == '012':
        timing = bow_case(data, sides, runtime)
        check(all(data['frames'][i]['poses'][side][1]=='CrossbowWeb' for i in (12,21,24) for side in sides),
              f'Missing crossbow cast: {name}')
    if skill == '013':
        timing = guard_case(data, sides)
        if suffix=='-both':
            label = '双方举盾 · 无来箭'
    if skill=='020':
        if suffix in SPIKE_VIEWS:
            timing = spike_counter(data, folder,sides[0])
        for i in sides:
            check(data['duration']==4 and all({'尖刺','坚固'}<=data[state][i]['buffs'].keys()
                                               for state in ('prepared','post_reset'))
                  and data['prepared'][i]['shields']==data['before'][i]['shields']
                  and all(data['frames'][n]['poses'][i][1]=='GuardWeb' for n in (9,15,26,43)),
                  f'Unexpected spiked shield upgrade or missing guard pose: {name}')
            if suffix!='-oblique':
                rig = json.loads((runtime/'assets/rigs/spartan_guard.json').read_text('utf8'))
                check_spike_pixels(folder/data['frames'][21]['image'],i,384/155*rig['source_scale'])
    if skill=='022':
        timing = lifesteal_case(data,sides,suffix,runtime)
    if skill=='030':
        timing = wall_case(data,folder,sides,suffix)
        if suffix not in WALL_VIEWS:
            label = '首次 · '+label
    if skill=='032':
        timing = trap_case(data,sides,suffix)
    if skill=='041':
        timing = palisade_case(data,folder,sides,suffix,runtime)
    if skill=='042':
        for side in sides:
            check('斯巴达' not in data['before'][side]['buffs'] and '斯巴达' in data['prepared'][side]['buffs']
                  and '斯巴达' in data['post_reset'][side]['buffs'] and data['gain_times'][side]==1.05
                  and all(data['frames'][k]['poses'][side][1]=='SpartanPowerWeb' for k in (10,20,21,30,41,60)),
                  f'Incorrect Spartan handoff: {name} side {side}')
            if suffix!='-oblique':
                check_power_shield(folder,data['frames'],side)
    if skill=='141':
        rig = json.loads((runtime/'assets/rigs/martial_saiyan.json').read_text('utf8'))
        for side in sides:
            poses = [f['poses'][side] for f in data['frames'][:-1]]
            check('赛亚人' not in data['before'][side]['buffs'] and '赛亚人' in data['prepared'][side]['buffs']
                  and '赛亚人' in data['post_reset'][side]['buffs'] and data['gain_times'][side]==1.19
                  and all(p[:2]==['martial','SaiyanWeb'] for p in poses)
                  and [rig['source_cels'][poses[k][2]] for k in (4,14,26,38)]==
                  ['saiyan-idle','saiyan-charge','saiyan-gold-charge','saiyan-gold-idle'],
                  f'Missing Saiyan poses or buff: {name} side {side}')
            if suffix not in ('-clean','-oblique'):
                check_saiyan_layers(folder,data['frames'],side)
    if skill in ('021','023'):
        timing = check_rush(data, sides, suffix)
        if suffix=='-stacked':
            check_shield_reach(json.loads((root/('native'+skill)/(skill+'.json')).read_text('utf8')), data)
    if skill == '031':
        timing = meteor_timing(data, events, sides)
        label = {'': '左侧选择', '-mirror': '右侧选择', '-both': '双方选择'}.get(suffix, label)
    if skill == '033':
        timing = sword_setup(data, sides, suffix == '-clean')
        label = '初施 · '+label
    if skill == '040':
        fx = json.loads((SUN/'source.json').read_text('utf8'))
        ref = next(r['events'] for r in fx['states'] if r['mode']=='hit' and r['target']==680)
        hit = min(events, key=lambda event:event['source'])['_native_contact']
        check(data['duration']==ref['end'] and all(e['hit'] and e['delay']==0 and
              ref['release']<e['_native_contact']<2.48 for e in events)
              and all(data['frames'][i]['poses'][side][1]=='SunlightWeb' for i in (24,27,30) for side in sides),
              f'Missing Sunlight cast or hit: {name}')
        if suffix in ('', '-mirror', '-both'):
            check_sunlight_front(folder/data['frames'][round((hit+.12)*FPS)]['image'])
        timing = {'event_map': [[0,0],[ref['release'],ref['release']],[hit,ref['contact']],
                                [hit+.58,ref['spire']],[2.48,2.48],[3.6,3.6]],
                  'phases': [[.35,'持剑'],[.7,'汇聚'],[1.3,'蓄满'],[1.35,'挥出'],[1.5,'推进'],
                             [ceil(hit*FPS)/FPS,'接触'],[round((hit+.12)*FPS)/FPS,'闪光'],
                             [round((hit+.58)*FPS)/FPS,'光柱'],[2.5,'收剑'],[3.1,'清场']]}
    if skill in ('140', '142'):
        timing = projectile_timing(data, events)
    if (skill=='131' and suffix!='-clean') or (skill=='142' and suffix in ('','-mirror','-both')):
        check_summon_layers(skill, folder, data['frames'], suffix)
    if skill=='111' and suffix in ('','-mirror','-both'):
        check_eye_insert(folder/data['frames'][16]['image'], sides)
        check_v7_flame(folder,data['frames'],sides)
    if skill=='142':
        check(all(f['poses'][s]==['ninja','BijuuWeb',i*3] if i<=52 else f['poses'][s][:2]==['ninja','Idle']
                  for i,f in enumerate(data['frames'][:-1]) for s in sides), 'Incorrect Bijuu reach or recovery')
    if skill == '132':
        check(all(data['frames'][22]['positions'][i][1] < data['frames'][0]['positions'][i][1]-120
                  and abs(data['frames'][67]['positions'][i][1]-data['frames'][0]['positions'][i][1]) < .05
                  for i in sides), 'Kikoho must rise and land by 3.35s on each casting side')
        impulses = data['native_impulses']
        check(len(impulses) == len(events) and data['duration'] == 4.8, 'Missing pressure tracks')
        for event, hits in zip(events, impulses):
            check(event['delay'] == 0 and len(hits) == 3 and
                  abs(hits[0] - event['_native_contact']) < .00001 and
                  1.08 < hits[0] < 1.73 < hits[1] < 2.38 < hits[2] < 3.31, 'Invalid pressure arrivals')
            # The bilateral cast misses both airborne actors, but still has three arrivals.
            side = event['target']
            before, after = data['before'][side]['hp'], event['after'][side]['hp']
            check(event['hit'] == (suffix != '-both') and (after < before if event['hit'] else after == before),
                  f'Unexpected pressure outcome: {name}')
            check(all(f['hp'][side] == (after if f['time']+1e-5 >= hits[0] else before) for f in data['frames']),
                  f'Unexpected pressure damage timing: {name}')
        primary = min(range(len(events)), key=lambda i: events[i]['source'])
        phases = [[.25, '屈膝'], [.3, '起跳'], [.6, '合掌'], [.9, '升空']]
        phases += [[ceil(t*FPS)/FPS, label] for t, label in zip(impulses[primary], ['第一压', '第二压', '第三压'])]
        timing = {'native_impulses': impulses, 'primary': primary, 'phases': [*phases, [2.65, '松手'], [3.1, '回落'], [3.35, '着地'], [3.5, '起身'], [4.8, '收尾']]}
    if skill in ('111','131'):
        motion='Amaterasu' if skill=='111' else 'Rashomon'
        for side in sides:
            check(all(f['poses'][side]==['ninja',motion,i*3]
                      for i,f in enumerate(data['frames'][:29 if skill=='111' else 12])),
                  f'Wrong ninja cast sample: {name}, side {side}')
    dependencies = list(RUNTIME.get(skill, []))
    if skill in ('031','033'):
        rig=f'assets/rigs/spartan_{skill}_cast.json'
        bank=json.loads((runtime/rig).read_text('utf8'))
        dependencies.extend([rig,BATTLE+'duel_body.gd','tools/animation/work/spartan-28/cast-review.json',*bank['sources']])
        motion='MeteorCast' if skill=='031' else 'SwordFieldCast'
        check(all(f['poses'][s]==['spartan',motion,i*3] for i,f in enumerate(data['frames'][:34]) for s in sides),
              f'Caster recovery or side does not match selection: {name}')
        if len(sides)==1:
            check(all(f['poses'][1-sides[0]][1]!=motion for f in data['frames'][:34]),'Non-caster performed a spell')
    if skill=='110':
        rig='assets/rigs/ninja_substitution.json'
        bank=json.loads((runtime/rig).read_text('utf8'))
        dependencies.extend([rig,BATTLE+'duel_body.gd','tools/animation/work/spartan-28/substitution-key-review.json',*bank['sources']])
        for v in data['native_visuals']:
            vanish=v['vanish']
            release=data['shot_release'] if vanish is not None else 0
            for tick,frame in enumerate(data['frames'][:-1]):
                t=tick/FPS
                if t>=v['duration']:break
                expected=0
                if vanish is not None and t>release:
                    expected=(int(18*(t-release)/(vanish-release)+.5) if t<vanish
                              else min(48,21+max(0,int((t-vanish-.267)*60+1e-7))))
                check(frame['poses'][v['source']]==['ninja','SubstitutionWeb',expected],
                      f"Substitution must follow the real incoming shot: {name}, {tick}, {expected}")
    if skill=='140':
        if not suffix:check_spirit_face(folder/data['frames'][34]['image'])
        bank=json.loads((runtime/'assets/rigs/martial_spirit.json').read_text('utf8'))
        dependencies.extend(['tools/animation/work/spartan-28/spirit-key-review.json',*bank['sources']])
        check(all(f['poses'][s]==['martial','SpiritWeb',min(394,i*3)]
                  for i,f in enumerate(data['frames'][:-1]) for s in sides), 'Spirit motion skipped a 60 Hz pose')
    if skill=='142':
        bank=json.loads((runtime/'assets/rigs/ninja_bijuu.json').read_text('utf8'))
        dependencies.extend(['assets/rigs/ninja_bijuu.json',BATTLE+'duel_body.gd',
                             'tools/animation/work/spartan-28/bijuu-key-review.json',*bank['sources']])
    for shared in ('engagement_contact.gd','web_source_clock.gd'):
        if (runtime/BATTLE/shared).is_file():
            dependencies.append(BATTLE+shared)
    if skill in ('132','123'):
        motion='KameWeb' if skill=='123' else 'KikohoWeb'
        check(all(f['poses'][side]==['martial',motion,min(i*3,268 if skill=='123' else 288)]
                  for i,f in enumerate(data['frames'][:-1]) for side in sides),
              f'Pose and web clock differ at 60 Hz: {name}')
        dependencies.extend(['tools/rig/bake_pressure_beam.py','assets/rigs/martial/rig.json','assets/rigs/martial_idle.json',
                             *['tools/animation/work/spartan-28/project-air/'+file for file in ('decode.cjs','review.json','study.json')]])
        if skill=='132':
            dependencies.append('assets/rigs/martial_jump.json')
    if skill in TRACED_HOLDS:
        stem,motion,_,_=TRACED_HOLDS[skill]
        dependencies.extend([f'assets/rigs/martial_{stem}_web.json','assets/presentation/fx/anime-static/source.json',
                             BATTLE+'anime_static_prop.gd'])
        if skill=='122':
            check(all(frame['poses'][i]==['martial','FlightWeb',tick*3]
                      for tick,frame in enumerate(data['frames'][:-1]) for i in sides),
                  f'Flight animation skipped a sampled pose: {name}')
            dependencies.extend(['tools/rig/bake_flight.py','tools/animation/work/spartan-28/flight-original/source.json',
                                 'assets/rigs/martial/rig.json','assets/rigs/martial_idle.json'])
        if skill=='132':
            dependencies.append('assets/presentation/fx/anime-static/tri-digits.png')
        check(all(data['frames'][24]['poses'][i][1]==motion for i in sides),f'Wrong source actor: {name}')
        if not suffix or skill=='120':check_hold_space(skill,folder,data['frames'],data,runtime)
    if skill=='120':
        dependencies.extend(['assets/rigs/martial_solar_web.json','assets/rigs/martial_idle.json',
                             'assets/rigs/martial/rig.json','tools/rig/solar_study.json','tools/rig/bake_solar_motion.py'])
        dependencies.extend(json.loads((runtime/'tools/rig/solar_study.json').read_text('utf8'))['source_files'])
        calibration=json.loads((runtime/'tools/rig/solar_study.json').read_text('utf8'))['project_adaptation']['temple_calibration']
        dependencies.extend(calibration['assets'])
        dependencies.extend('tools/animation/work/spartan-28/solar-head-study/'+n for n in calibration['evidence'])
        dependencies.extend(json.loads((runtime/'tools/rig/solar_study.json').read_text('utf8'))['project_adaptation']['key_pose_gate']['evidence'])
        check(all(data['frames'][24]['poses'][i][1]=='SolarWeb' for i in sides),f'Wrong original motion: {name}')
        check_hold_space(skill,folder,data['frames'],data,runtime)
    if skill in WEB_COMMON and len(sides)==1:
        dependencies.extend(RUNTIME.get(opponent,[]))
    if skill=='013' or (skill in ('110','133') and opponent=='012'):
        dependencies.extend(RUNTIME['012'])
    if opponent=='010':
        dependencies.extend(RUNTIME['010'])
    if opponent=='011':
        dependencies.extend(RUNTIME['011'])
    if opponent=='021':
        dependencies.extend(RUNTIME['021'])
    if opponent=='001':
        dependencies.extend([BATTLE+'jump_motion.gd', BATTLE+'jump_effect.gd', BATTLE+'jump_effect_ring.gdshader',
                             'assets/rigs/spartan_jump.json', 'assets/presentation/fx/jump/source.json',
                             'games/xubodang/shared/skills/jump_arc.json'])
    if skill=='131':
        marker='RASHOMON_HIDDEN_OK' if suffix=='-clean' else 'RASHOMON_COLUMN_OK'
        check(marker in log,f'Missing in-engine gate check: {marker}')
        fx=json.loads((runtime/RUNTIME[skill][0]).read_text('utf8'))
        files=[name for layer in fx['layers'].values() for name in layer['sheets']]
        dependencies.extend((RASHOMON.parent/name).relative_to(PROJECT).as_posix() for name in files)
    for path in dependencies:
        check(data['sources'].get(path) == sha(runtime/path), f'Capture source missing or changed: {path}')
    frames = data['frames']
    check(len(frames)==ceil(data['duration']*FPS-.00001)+1 and
          all(abs(f['time']-(data['duration'] if i==len(frames)-1 else i/FPS))<.0001 for i,f in enumerate(frames)),
          f'Incomplete capture: {name}')
    if skill in POSE_BANKS:
        path, motion, _ = POSE_BANKS[skill]
        check('占位' not in SKILLS[skill]['note'] and data['sources'].get(path) == sha(runtime/path),
              f'Missing or outdated skeletal motion: {name}')
        check(all(any(frame['poses'][side][1] == motion for frame in frames) for side in sides),
              f'Missing {motion} cast: {name}')
        if skill == '131':
            check(data['duration'] == 2.5 and all(frames[4]['poses'][side][1] == motion for side in sides),
                  f'Missing Rashomon cast at ground contact: {name}')
    proof = verify_endpoint(folder, name, data, log)
    frames[-1]['terminal'] = True
    media = encode_media(folder, name, frames, proof, record.read_bytes(), FPS, sides, costume)
    return {'id': name, 'label': label, **timing, **media, 'post_reset': data['post_reset'],
            'duration': data['duration'], 'frame_steps':True, 'capture_sources': data.get('sources', {}),
            'selected': data['selected'], 'effective': data['effective']}


def encode_media(folder, name, frames, proof, record_bytes, fps, sides, costume, *, domain=False):
    digest = hashlib.sha256(record_bytes)
    for i, frame in enumerate(frames):
        exact_end = i == len(frames)-1 and frame.get('terminal')
        error = i/fps-frame['time']
        valid_time = -.00001 <= error < 1/fps if exact_end else abs(error) < .0001
        check(frame['image'] == f'{name}-{i:04}.png' and valid_time,
              f'Unexpected frame at {name} #{i}')
        check(all(frame['poses'][side][0] == costume for side in sides),
              f'Unexpected costume at {name} #{i}')
        image = (folder / frame['image']).read_bytes()
        width, height = int.from_bytes(image[16:20], 'big'), int.from_bytes(image[20:24], 'big')
        shape=(width,height)==(960,400) if domain else width * 9 == height * 16
        check(image.startswith(b'\x89PNG') and shape, f'Unexpected PNG size: {name} #{i}')
        digest.update(hashlib.sha256(image).digest())
    output = OUT / 'media' / f'{name}-{digest.hexdigest()[:12]}.mp4'
    if not output.exists():
        subprocess.run(['ffmpeg', '-v', 'error', '-n', '-framerate', str(fps), '-i', str(folder / (name+'-%04d.png')),
                        '-frames:v', str(len(frames)), '-an', '-c:v', 'libx264', '-pix_fmt', 'yuv420p',
                        '-crf', '17', '-g', str(fps), '-movflags', '+faststart', str(output)], check=True)
    streams = json.loads(subprocess.check_output(['ffprobe', '-v', 'error', '-count_frames', '-show_streams',
                                                 '-of', 'json', str(output)]))['streams']
    check(len(streams) == 1 and int(streams[0]['nb_read_frames']) == len(frames)
          and (streams[0]['width'], streams[0]['height']) == (width, height), f'Invalid output: {name}')
    reset_image = output.with_suffix('.png')
    if not reset_image.exists():
        shutil.copyfile(proof, reset_image)
    check(sha(reset_image) == sha(proof), f'Incorrect reset evidence: {name}')
    return {'video': output.relative_to(OUT).as_posix(), 'reset_image': reset_image.relative_to(OUT).as_posix(),
            'reset_sha256': sha(proof), 'count': len(frames), 'sha256': sha(output),
            'capture_sha256': digest.hexdigest()}


def append_sword_rounds(folder):
    """Attach the recorded consecutive turns to their matching, already published setup."""
    path = OUT/'033.json'
    manifest = json.loads(path.read_text('utf8'))
    setup = [case for case in manifest['cases'] if 'round' not in case]
    check([case['id'] for case in setup] == ['033'+suffix for suffix in VIEWS], 'Incomplete sword setup')
    log = folder.with_suffix('.log').read_text('utf8')
    check('SWORD_CHAIN_OK 5 ' in log and 'ERROR:' not in log and 'FATAL:' not in log, 'Unverified sword chain')
    sources = json.loads((folder/'sources.json').read_text('utf8'))
    captured = manifest['capture_sources']
    # Match the accepted capture, even if another skill has since updated a shared dispatcher.
    check(set(RUNTIME['033']+RUNTIME['031']).issubset(sources) and
          all(sources[p] == captured[p] for p in sources.keys() & captured.keys()), 'Mixed capture generations')
    check(all(sha(PROJECT/name) == digest for name,digest in manifest['sources'].items()), 'Sword source changed')
    records = json.loads((folder/'rounds.json').read_text('utf8'))
    actions = [('033','入阵','Idle'), ('003','蓄气','Xu'), ('000','直刺','SpartanThrust'),
               ('012','弩箭','Crossbow'), ('031','陨石术','Defeat')]
    check(len(records) == len(actions), 'Incomplete sword sequence')
    cases = []
    for i, (data, (skill, title, motion)) in enumerate(zip(records,actions)):
        name, frames, fps = data['name'], data['frames'], data['fps']
        start, end, duration = data['source_start'], data['source_terminal'], data['duration']
        terminal, ops = data['terminal'], data['source_ops']
        last = i == len(actions)-1
        check(name == f'round-{i+1:02}-{skill}' and data['selected'] == [skill,'003']
              and data['field_id'] == records[0]['field_id'] and '无限' in data['prepared'][0]['buffs']
              and len([v for v in data['native_visuals'] if v['field'] and v['source']==0 and v['id']=='033']) == 1,
              f'Missing continuous sword field: {name}')
        check(fps == 60 and len(frames) == ceil(duration*fps-.00001)+1
              and frames[-1]['terminal'] and frames[-1]['time'] == duration and frames[-1]['sword_clock'] == end
              and all(abs(f['sword_clock']-start-f['time']) < .00001 for f in frames[:-1])
              and any(f['poses'][0][1] == motion for f in frames[:-1]), f'Invalid recorded clock or motion: {name}')
        if last:
            check(data['ended'] and not data['retained'] and end is None and not terminal['visible']
                  and terminal['end_visible'] and terminal['result']=='平局' and frames[-1]['hp']==[0,0],
                  'Sword field was not cleared on result')
        else:
            check(data['retained'] and terminal['visible'] and terminal['kind']=='next_turn' and not data['ended']
                  and start+duration <= end < data['source_end'] <= records[i+1]['source_start'],
                  f'Sword clock stalled in selection: {name}')
        events = [event for event in data['events'] if event['kind']=='sword']
        owners = [owner for owner in data['native_owners'] if owner['field']]
        check(len(events)==len(owners)==int(i>0) and len(ops)==i and (not i or ops[:-1]==records[i-1]['source_ops']),
              f'Unexpected sword history: {name}')
        phases = [[.15,'起阵'], [.7,'入阵'], [1.2,'环绕']] if not i else []
        if i:
            shot, event = ops[-1], events[0]
            hit = event['_native_contact']
            check(owners[0]['contact']==hit and event['hit'] and shot['hit'] and shot['start']==start
                  and shot['target_height']==0 and abs(shot['contact']-start-hit)<.00001
                  and shot['loose']<shot['contact']<shot['refill']<shot['ready']<start+duration,
                  f'Incorrect per-turn sword event: {name}')
            phases = [[.0667,'离阵'], [.2,'飞行'], [ceil(hit*fps)/fps,'剑命中'],
                      [ceil((shot['ready']-start)*fps)/fps,'补位']]
            if skill in ('000','012'):
                check(frames[45]['poses'][1][1]=='Hurt' and data['events'][-1]['_legacy_contact']>hit,
                      f'Lost second hit: {name}')
                phases.append([.75,title+'受击'])
            if last:
                phases.extend([[1.7,'触地'], [1.95,'双方受击'], [3.7,'焦坑']])
        phases.append([duration, '平局清场' if last else '选招留场'])
        for frame in frames:
            hp = [side['hp'] for side in data['before']]
            for event in data['events']:
                at = event.get('_native_contact', event.get('_legacy_contact'))
                if frame['time']+.00001 >= at:
                    hp[event['target']] = event['after'][event['target']]['hp']
            check(frame['hp']==hp, f'Unexpected HUD: {frame["image"]}')
        media = encode_media(folder,name,frames,folder/frames[-1]['image'],
                             json.dumps(data,sort_keys=True).encode(),fps,[0,1],'spartan')
        note = '同局连续采集，每回合预置 4 气。右侧按实机剑阵时钟出剑，只对照剑阵。'
        note += '平局后清场。' if last else f'选招时剑阵时钟 {end:.3f} 秒。'
        cases.append({'id':name, 'round':i+1, 'label':f'连续第 {i+1} 回合 · '+title+('与飞剑' if i else ''),
                      'fps':fps, 'duration':duration, 'phases':sorted(phases), 'note':note, **media,
                      **{key:data[key] for key in ('terminal','source_start','source_terminal','source_end','source_ops',
                                                  'selected','effective','events','native_owners')}})
    manifest.update(cases=setup+cases, round_sources=sources, rounds_sha256=sha(folder/'rounds.json'))
    path.write_text(json.dumps(manifest,ensure_ascii=False,indent=2,allow_nan=False),'utf8')
    shutil.copyfile(HERE/'native-compare.html',OUT/'compare.html')
    print('SWORD_PREVIEW_OK', [(c['id'], c['count']) for c in cases])


CLASSIC_CHARGES = {'martial':('龙珠 · 聚气',16), 'ninja':('忍者 · 结印',44), 'spartan':('斯巴达 · 立矛',30)}


def classic_charge_case(root, outfit, runtime):
    name = '003-classic-'+outfit
    label, gain_tick = CLASSIC_CHARGES[outfit]
    folder = root/('native'+name)
    record = folder/(name+'.json')
    data = json.loads(record.read_text('utf8'))
    log = folder.with_suffix('.log').read_text('utf8')
    check('CLASSIC_CHARGE_OK '+name+' ' in log and 'ERROR:' not in log and 'FATAL:' not in log,
          f'Unverified classic charge: {name}')
    check(data['id']=='003' and data['presentation_profile']=='classic' and data['outfit']==outfit
          and data['setup']=={'spartan':[], 'martial':[['113','002']], 'ninja':[['110','002']]}[outfit]
          and data['selected']==data['effective']==['003','002'] and data['next_turn'] and data['fps']==60,
          f'Unexpected matchup: {name}')
    if runtime!=PROJECT:
        if 'capture_snapshot' in data:
            stamp = data['capture_snapshot']
            check(Path(stamp['root']).samefile(runtime) and stamp['sha256']==sha(runtime/'capture-snapshot.json'),
                  f'Wrong capture snapshot: {name}')
        # Earlier formal charge captures identify their actual runtime by
        # every declared source digest; verify all of them below, as for
        # native_run captures. Do not fabricate a missing snapshot stamp.
    bank = f'assets/rigs/{outfit}_charge.json'
    check({bank,'tools/animation/work/spartan-28/classic_charge_run.gd',
           'games/xubodang/shared/skills/charge_field.gd','games/xubodang/shared/skills/charge.gd'}<=data['sources'].keys(),
          f'Missing classic charge sources: {name}')
    for path,digest in data['sources'].items():
        check(sha(runtime/path)==digest, f'Classic charge fingerprint mismatch: {path}')
    ticks = len(json.loads((runtime/bank).read_text('utf8'))['orders'])
    frames, duration = data['frames'], data['duration']
    check(abs(data['length']-ticks/60)<1e-6 and abs(data['gain']-gain_tick/60)<1e-6
          and duration+1e-6>=data['length'] and len(frames)==ceil(duration*60-1e-5)+1
          and frames[-1]['terminal'] and frames[-1]['time']==duration, f'Incorrect classic charge time: {name}')
    for i,frame in enumerate(frames):
        active = i<ticks
        pose = frame['poses'][0]
        check(frame['field']==active and pose[:2]==[outfit, 'Xu' if active else 'Idle']
              and (not active or i-1<=pose[2]<=i), f'Wrong charge field or pose: {frame["image"]}')
    media = encode_media(folder,name,frames,folder/frames[-1]['image'],record.read_bytes(),60,[0],outfit)
    return {'id':name, 'label':'常规 · '+label, **media, 'presentation_profile':'classic',
            'duration':duration, 'fps':60, 'frame_steps':True, 'selected':data['selected'], 'effective':data['effective'],
            'capture_sources':data['sources'], 'setup':data['setup'],
            'profile_note':('武道常规蓄气，按原动作格和常规得气拍对齐。' if outfit=='martial' else '常规舞装蓄气，缺少这套动作的原参考片。右侧网页按得气和末帧对齐。'),
            'phases':[[0,'起势'],[gain_tick/60,'得气'],[(ticks-1)/60,'收势'],[duration,'复位']],
            'event_map':[[0,0],[gain_tick/60,2/3],[duration,3.1]]}


def build(root, skill, snapshot=None):
    if skill in ('111','131','142'):
        subprocess.run([sys.executable,'-B','-X','utf8',str(PROJECT/'tools/rig/check_action_sources.py'),skill],check=True)
    hashes = source_hashes(skill)
    runtime = PROJECT
    provenance = {}
    if snapshot:
        runtime = snapshot.resolve(strict=True)
        evidence = runtime/'capture-snapshot.json'
        record = json.loads(evidence.read_text('utf8'))
        check(Path(record['origin']).resolve()==PROJECT and Path(record['snapshot']).resolve()==runtime,
              'Snapshot does not belong to this project')
        for name,digest in record['runtime_sources'].items():
            check(sha(runtime/name)==digest, f'Snapshot changed: {name}')
        for name,digest in hashes.items():
            if name.startswith('assets/'):
                check(sha(runtime/name)==digest, f'Packed asset differs from snapshot: {name}')
        provenance = {'sha256':sha(evidence), 'driver':sha(runtime/'tools/animation/work/spartan-28/native_run.gd')}
    views = VIEWS | BOW_VIEWS if skill=='012' else VIEWS
    if skill in EXTRA_SCENES:
        views=VIEWS|EXTRA_SCENES[skill]
    if skill in ('021','023'):
        views = VIEWS | RUSH_VIEWS
    if skill=='020':
        views = VIEWS | SPIKE_VIEWS
    if skill=='022':
        views = VIEWS | DRAIN_VIEWS
    if skill=='030':
        views = WALL_VIEWS | VIEWS
    if skill=='032':
        views = VIEWS | TRAP_VIEWS
    if skill=='041':
        views = VIEWS | WALLSHOT_VIEWS
    if skill in WEB_COMMON:
        views = VIEWS | COMMON_VIEWS
    if skill=='131':
        views={'-orb':'拦截基础波 · 左侧','-mirror-orb':'拦截基础波 · 右侧','-arrows':'拦截十字弩',
               '':'左侧施放 · 无来袭','-mirror':'右侧施放 · 无来袭','-both':'双方施放','-clean':'仅动作'}
    if skill=='000':
        views |= {'-block':'对圆盾 · 格挡','-dig':'对挖地 · 落空'}
    if skill in WEB_COMMON or skill in EXTRA_SCENES or skill in ('010', '011', '012', '013', '020', '021', '022', '023', '030', '032','041','042','131','141'):
        missing = [skill+s for s in views if not (capture_folder(root,skill,s)/(skill+s+'.json')).is_file()]
        check(not missing, f'Incomplete native comparison: {missing}')
    if skill in ('010','013','020','023'):
        check_shield_layers(root,skill)
    if skill=='022':
        check_lifesteal_aura(root/'native022/022-0014.png',root/'native022-clean/022-clean-0014.png')
    if skill == '011':
        check_dig_layers(root/'native011', root/'native011-clean')
    (OUT / 'media').mkdir(parents=True, exist_ok=True)
    cases = [package_case(root, skill, suffix, label, runtime) for suffix, label in views.items()
             if not suffix or capture_folder(root,skill,suffix).is_dir()]
    captured = cases[0]['capture_sources']
    if skill=='003':
        # native_run inventories unrelated skills too. Keep the complete inventory
        # per take, and require all shared, charge and opponent inputs to match.
        unrelated=set(RUNTIME['120'])-set(RUNTIME['003'])-set(RUNTIME['002'])
        captured={k:v for k,v in captured.items() if k not in unrelated}
        for case in cases:
            inventory=case['capture_sources']
            check({k:v for k,v in inventory.items() if k not in unrelated}==captured,
                  f"Charge capture sources differ: {case['id']}")
    else:
        check(all(case.pop('capture_sources') == captured for case in cases), 'Capture sources differ between scenes')
    if skill=='003':
        for case in cases:
            case['label'] = '网页候选 · '+case['label']
        cases.extend(classic_charge_case(root,outfit,runtime) for outfit in CLASSIC_CHARGES)
    source = WEB_SKILLS[skill]
    manifest = {'title': source['name'], 'entry': source['entry'], **SKILLS[skill],
                'id': skill, 'fps': FPS, 'cases': cases, 'sources': hashes, 'capture_sources': captured}
    if skill=='111':
        manifest['effect_page']='/outputs/'+manifest['pose']
    if skill=='131':
        ref=json.loads((PROJECT/'tools/rig/action_sources.json').read_text('utf8'))['131']['fx']
        manifest['reference_clip']=ref['clips']['anime']
    if skill in ('111','131'):
        manifest['motion_reference']={'page':'ninja-motion-reference.html?action='+skill,'required':True}
        manifest['phases']=sorted(manifest.get('phases',[])+(
            [[.35,'掩眼'],[1.3,'放手']] if skill=='111' else [[0,'举手横收']]))
    if skill=='131':
        for case in cases:
            if case['id'].endswith(('-orb','-arrows')):
                case['phases']=sorted(manifest['phases']+[[1.2,'发射'],[1.4,'拦截']])
    if skill=='003':
        manifest['motion_reference']={'page':'solar-motion-reference.html?charge=web'}
        manifest['phases']=sorted(manifest['phases']+[[.5,'分手'],[.6,'交叉'],[.67,'下拉']])
        for case in cases:
            if case['id']=='003-classic-martial':
                case['phases']=sorted(case['phases']+[[.1,'分手'],[.2,'交叉']])
            elif case['id'] in ('003-spartan','003-ninja'):
                pose_phases=([[.3,'压矛'],[.48,'举矛'],[.67,'立矛']] if case['id']=='003-spartan'
                             else [[.54,'抬肘'],[.67,'胸前聚气'],[2.4,'放手回守']])
                case['phases']=sorted(case.get('phases',SKILLS[skill]['phases'])+pose_phases)
            elif case['id'].endswith(('ninja','spartan')):
                case.setdefault('phases',SKILLS[skill]['phases'])
            elif 'phases' in case:
                case['phases']=sorted(case['phases']+[[.5,'分手'],[.6,'交叉'],[.67,'下拉']])
        manifest['source_events'] = json.loads((CHARGE_WEB/'source.json').read_text('utf8'))['events']
    if snapshot:
        provenance['workspace_differences'] = [k for k,v in captured.items()
                                               if not (PROJECT/k).is_file() or sha(PROJECT/k)!=v]
        manifest['capture_snapshot'] = provenance
    if skill == '140':
        manifest['motion_reference']={'page':'spirit-motion-reference.html'}
        manifest['source_timeline'] = json.loads((SPIRIT/'source.json').read_text('utf8'))['timeline']
    if skill == '033':
        manifest['source_duration'] = json.loads((SWORD/'source.json').read_text('utf8'))['duration']
    if skill in ('132','123'):
        manifest['motion_reference']={'page':f'air-motion-reference.html?action={skill}'}
    if skill in ('031','033'):
        manifest['motion_reference']={'page':f'cast-motion-reference.html?action={skill}'}
    if skill == '110':
        manifest['motion_reference']={'page':'substitution-motion-reference.html'}
    if skill == '142':
        manifest['motion_reference']={'page':'bijuu-motion-reference.html','required':True}
    if skill == '122':
        manifest['motion_reference']={'page':'flight-motion-reference.html'}
    if skill == '120':
        events = json.loads(SOLAR.read_text('utf8'))['events']
        labels = {'prepare':'准备', 'flare':'亮源', 'spread':'放射', 'exposed':'曝光',
                  'white':'冲白', 'recover':'回落', 'clear':'消散'}
        manifest['phases'] = [[ceil(events[key]*FPS)/FPS, label] for key, label in labels.items()]
        manifest['phases'] = [[0,'起手'],[.35,'展开'],[.5,'抬臂'],[.6,'贴太阳穴'],*manifest['phases'][1:],[1.32,'前移'],[1.54,'出拳'],[1.98,'后撤'],[2.63,'回待机']]
        manifest['phases'].sort()
        manifest['motion_reference'] = {'page':'solar-motion-reference.html',
            'study_sha256':sha(PROJECT/'tools/rig/solar_study.json'),
            'clip_sha256':sha(PROJECT/'assets/rigs/martial_solar_web.json')}
    if skill in ('003','120'):
        ref=PROJECT/'tools/animation/outputs/martial-motion-reference.json'
        banks=json.loads(ref.read_text('utf8'))['banks']
        names=('charge_web','charge') if skill=='003' else ('run','light','light_miss','retreat')
        for name in names:
            check(banks[name]['sha256']==sha(runtime/f'assets/rigs/martial_{name}.json'),
                  f'Stale comparison skeleton {name}, run export_solar_reference.py')
        manifest['motion_reference']['martial_sha256']=sha(ref)
    # Publish the manifest last. A browser can keep using the previous
    # complete list of content-addressed videos while new ones are encoded.
    temp = OUT / 'compare.html.tmp'
    shutil.copyfile(HERE / 'native-compare.html', temp)
    temp.replace(OUT / 'compare.html')
    pending = OUT / (skill + '.json.tmp')
    pending.write_text(json.dumps(manifest, ensure_ascii=False, indent=2), 'utf8')
    pending.replace(OUT / (skill + '.json'))
    registry = ANIMATION/'outputs/captures.js'
    captures = json.loads(registry.read_text('utf8').split('=', 1)[1].rstrip(';\n\r '))
    key = f'native-godot/{skill}/{skill}.json' if OUT.name==skill else f'native-godot/{skill}.json'
    if key not in captures:
        captures.append(key)
        registry.write_text('window.localCaptures=' + json.dumps(captures) + ';\n', 'utf8')
    print('NATIVE_PACK_OK', skill, [(case['id'], case['count']) for case in cases])


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('root', type=Path)
    parser.add_argument('skill', choices=[*SKILLS, '033-rounds'])
    parser.add_argument('--output-root', type=Path, help='Publish under <root>/<skill>/ instead of the legacy flat directory')
    parser.add_argument('--snapshot', type=Path, help='Verify capture hashes against a frozen project copy')
    args = parser.parse_args()
    if args.skill == '033-rounds':
        if args.snapshot or args.output_root:
            parser.error('033-rounds appends only to the existing sword setup')
        append_sword_rounds(args.root)
    else:
        if args.output_root:
            OUT = args.output_root.resolve()/args.skill
        build(args.root, args.skill, args.snapshot)
