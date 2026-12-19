"""Refresh selected resources from reviewed generated art and the explicit video override.
No download, model invocation, source art editing, or publication occurs here.
"""
from pathlib import Path
from tempfile import NamedTemporaryFile
import json
import re
import hashlib

ROOT = Path(__file__).resolve().parents[1]
MANIFEST = ROOT / 'assets/faefever_v2/manifest.json'


def selection(retained_paths=()):
    catalog = json.loads(MANIFEST.read_text(encoding='utf-8-sig'))
    entries = catalog.get('assets', {})
    if not entries:
        raise ValueError('No adopted final artwork has been registered.')
    # Explicit 2026-10-19 user override: the two-room postal interior is exact
    # authored art, not an ImageGen role. Keep the exception pinned and narrow.
    room_path = 'res://assets/authoring/post_office_20261019/room_pair.jpg'
    room_provenance = ROOT / 'assets/authoring/post_office_20261019/provenance.json'
    room_info = json.loads(room_provenance.read_text(encoding='utf-8'))
    room_hash = hashlib.sha256((ROOT / room_path[6:]).read_bytes()).hexdigest()
    if (room_info.get('source_kind') != 'user_supplied_scene_exact_bytes'
            or room_info.get('ai_generated') is not False
            or room_hash != room_info.get('sha256')
            or room_hash != '5bef8c44b16c09eb31d60395b6b4d56b11b574d9ba70acdd2ccb2f8de1e04e8b'):
        raise ValueError('Supplied postal interior differs from the authorized original.')
    # 2026-11-16 explicit replacement: preserve the old source above, select the
    # new author's saved PSD composite without layer reconstruction or recolor.
    room_path = 'res://assets/authoring/post_office_20261116/room_pair.png'
    current = json.loads((ROOT / 'assets/authoring/post_office_20261116/provenance.json').read_text(encoding='utf-8'))
    if (current.get('source_kind') != 'user_psd_saved_composite'
            or current.get('source_sha256') != '7c81c89043f54219d0852c74b7aa78fb0d7216760816c8190197510dd80961da'
            or current.get('ai_generated') is not False
            or current.get('dimensions') != [5120, 1440]
            or hashlib.sha256((ROOT / room_path[6:]).read_bytes()).hexdigest() != current.get('sha256')
            or current.get('sha256') != 'b7ff790a70d11f9212c2b91781434ea9ca710f2d5fa8aa8004b1d82d3fe71e21'):
        raise ValueError('New postal PSD composite differs from the authorized export.')
    card_dir = ROOT / 'assets/authoring/post_office_20261116/postcards'
    card_data = json.loads((card_dir / 'cards.json').read_text(encoding='utf-8'))
    if card_data.get('source_sha256') != current['source_sha256'] or card_data.get('ai_generated') is not False:
        raise ValueError('Postcard layers must come from the authorized PSD.')
    for name, expected in card_data['files'].items():
        if Path(name).name != name or not name.endswith('.png') or hashlib.sha256((card_dir/name).read_bytes()).hexdigest() != expected:
            raise ValueError('Postcard layer export differs from its source receipt.')
    paths = {'res://assets/ui/nameplate_control.png',
             'res://data/campaign/five_days.json',
             'res://assets/authoring/post_office_20261120/post_office_base_no_clock.png',
             'res://assets/authoring/post_office_20261120/post_office_counter_foreground.png',
             'res://scenes/final_slice.tscn',
             'res://assets/authoring/neighbours_20261109/naonao.png',
             'res://assets/authoring/neighbours_20261109/food_truck_guest.png',
             'res://assets/ui/confirmation_20261109/rounded_paper.png',
             'res://scripts/rebuild/field_book.gd',
             'res://scripts/rebuild/field_observation.gd',
             'res://assets/fonts/SolmereSans.ttf',
             'res://assets/fonts/Caveat.ttf', room_path}
    postal = json.loads((ROOT / 'assets/authoring/post_office_20261120/layered_scene_provenance.json').read_text(encoding='utf-8'))
    if postal.get('approved_source_composite_sha256') != current['sha256']:
        raise ValueError('The selected post office must derive from the approved full PSD composite.')
    for role in ('post_office_base_no_clock', 'post_office_counter_foreground'):
        asset = postal['derived_assets'][role]
        selected = asset['path']
        if selected not in paths or hashlib.sha256((ROOT / selected[6:]).read_bytes()).hexdigest() != asset['sha256']:
            raise ValueError(f'Selected post-office artwork differs from its approved export: {role}')
    # 2026-12-04 user supplied layered title/backpack and opening-film adoption.
    # These are loaded dynamically and do not enter the static source closure.
    paths.update({'res://assets/ui/inspection/loupe.png', 'res://assets/ui/inspection/envelope.png',
                  'res://assets/authoring/postal_loft_20261205/loft.png'})
    paths.update('res://assets/ui/inspection/' + name + '.png' for name in ('paw_seal', 'parcel_dent', 'bent_case'))
    paths.update({
        'res://assets/chess_corner/carved_pieces.png',
        'res://assets/authoring/opening_cover_20261204/cover_background_2x.png',
        'res://assets/authoring/opening_cover_20261204/scroll_overlay_clean.png',
        'res://assets/authoring/opening_cover_20261205/loft_bedroom.png',
        *('res://assets/authoring/opening_cover_20261204/elements/' + name + '.png'
          for name in ('logo', 'start', 'chapter', 'setting', 'exit')),
        'res://assets/authoring/backpack_20261204/backpack_open_cw90_inventory_grid.png',
        'res://assets/authoring/opening_20261204/desk_last_frame.webp',
        'res://assets/authoring/opening_20261204/solmere_opening.ogv',
        'res://assets/authoring/opening_20261204/solmere_opening_playback.ogv',
        'res://assets/authoring/opening_20261204/solmere_opening_embedded_audio.ogg',
    })
    paths.update({
        'res://assets/authoring/quickbar_20261106/nameplate.png',
        'res://assets/authoring/dialogue_20261105/paper_dialogue_weak_v2.png',
        'res://assets/authoring/dialogue_20261105/paper_dialogue_weak_v3.png',
        'res://scripts/ui/backpack_feathers.gdshader',
        'res://scripts/ui/opening_scroll.gdshader',
        'res://scripts/campaign/postal_reconciliation.gd',
        'res://scripts/campaign/postal_reconciliation_rules.gd',
        'res://scripts/ui/stationery_grain_material.tres',
    })
    paths.update({
        'res://assets/authoring/nanxing_bone_20261204/' + filename
        for filename in ('bone.jpg', 'quantity.png', 'handoff.png', 'submitted.png', 'complete.png')
    })
    paths.update({'res://assets/authoring/heirloom/closed.png', 'res://assets/authoring/heirloom/open.png', 'res://assets/authoring/heirloom/suitcase.png', 'res://assets/authoring/heirloom/lock_top.png', 'res://assets/authoring/heirloom/suitcase_icon.png'})
    photos = json.loads((ROOT / 'data/campaign/grandma_photos.json').read_text(encoding='utf-8'))
    paths.update(photo['path'] for photo in photos.values())
    binding = ROOT / 'assets/authoring/grandma_notebook_20261205'
    receipt = json.loads((binding / 'provenance.json').read_text(encoding='utf-8'))
    for item in (*receipt['states'].values(), *receipt['moving_parts'].values()):
        resource = binding / item['file']
        if hashlib.sha256(resource.read_bytes()).hexdigest() != item['sha256']:
            raise ValueError(f'Notebook art differs from its source receipt: {resource.name}')
        paths.add('res://' + resource.relative_to(ROOT).as_posix())
    journal_art = ROOT / 'assets/authoring/grandma_journal_20261205'
    paths.update('res://' + page.relative_to(ROOT).as_posix() for page in journal_art.glob('*.png'))
    mail = ROOT / 'assets/authoring/campaign_mail_20261204'
    for artwork in sorted(mail.iterdir()):
        if artwork.suffix in {'.jpg', '.png'}:
            paths.add('res://' + artwork.relative_to(ROOT).as_posix())
    # Recovered cooking loads ingredient art/audio through data manifests.
    # Select their actual imported resources as well as script dependencies.
    kitchen = ROOT / 'modules/restaurant'
    for resource in kitchen.rglob('*'):
        if resource.is_file() and resource.suffix.lower() in {'.gd', '.tscn', '.tres', '.gdshader', '.png', '.jpg', '.jpeg', '.ttf', '.wav', '.ogg'} and not resource.name.endswith('_test.gd'):
            paths.add('res://' + resource.relative_to(ROOT).as_posix())
    # Upstream runtime types also refer to each other by class_name. Include
    # their resource graph explicitly instead of relying only on quoted paths.
    for addon in ('phantom_camera', 'dialogue_manager'):
        for path in (ROOT / 'addons' / addon).rglob('*'):
            if path.is_file() and path.suffix.lower() in {'.gd', '.tres', '.tscn', '.svg', '.png', '.ttf', '.translation'}:
                paths.add('res://' + path.relative_to(ROOT).as_posix())
    # The preset also records later explicit runtime adoptions (street art,
    # shaders and authored dialogue). Refreshing the older catalog must not
    # silently undo those reviewed selections.
    for path in retained_paths:
        if (not path.startswith('res://') or '..' in Path(path[6:]).parts
                or not (ROOT / path[6:]).is_file()):
            raise ValueError(f'Existing selected runtime resource is missing or invalid: {path}')
        paths.add(path)
    for key, entry in entries.items():
        authorized_video = (isinstance(entry, dict) and key in {'CHAR_courier','CHAR_courier_walk',
                            *('CHAR_courier_walk_'+str(i) for i in range(5))}
                            and entry.get('source_kind') == 'user_video_extraction'
                            and entry.get('source_video_sha256') == catalog.get('user_animation_override',{}).get('source_video_sha256')
                            and len(entry.get('source_video_sha256','')) == 64)
        authorized_pdf = (isinstance(entry, dict) and key in catalog.get('settings_ui_override', {}).get('scope', [])
                          and entry.get('source_kind') == 'user_pdf_embedded_image_exact_bytes'
                          and entry.get('source_pdf_sha256') == catalog.get('settings_ui_override', {}).get('source_pdf_sha256')
                          and entry.get('source_pdf_sha256') == 'ff54771c8c7d98ee2d9cfeeac496eb203a324ebc96a3b9a5dcba9853f19c191f')
        if not isinstance(entry, dict) or not (entry.get('ai_generated') is True or authorized_video or authorized_pdf):
            raise ValueError(f'{key}: no explicit generated-asset provenance')
        path = entry.get('path', '')
        if not path.startswith('res://assets/faefever_v2/') or '..' in Path(path[6:]).parts:
            raise ValueError(f'{key}: runtime artwork is outside the approved asset tree')
        local = ROOT / path[6:]
        if not local.is_file():
            raise ValueError(f'{key}: adopted asset is missing: {path}')
        paths.add(path)
    # Selected scene dependencies do not recursively include every GDScript preload.
    # Explicitly walk the runtime source closure, including dynamically mounted roots.
    source_suffixes = ('.gd', '.gdshader', '.gdshaderinc', '.tscn', '.tres')
    pending = [path for path in paths if path.endswith(source_suffixes)]
    visited = set()
    while pending:
        resource = pending.pop()
        if resource in visited:
            continue
        visited.add(resource)
        local = ROOT / resource[6:]
        if not local.is_file():
            raise ValueError(f'Missing runtime source dependency: {resource}')
        if resource.startswith(('res://addons/phantom_camera/', 'res://addons/dialogue_manager/')):
            # These complete upstream graphs were selected above. Their editor
            # utilities also mention optional upstream test/example paths.
            # Treating every such string as our game dependency is incorrect.
            continue
        source = local.read_text(encoding='utf-8-sig')
        for dependency in re.findall(r'''res://[^"'\s]+\.(?:gdshaderinc|gdshader|gd|tscn|tres|ttf)(?=["'\s])''', source):
            if dependency not in paths:
                paths.add(dependency)
                if dependency.endswith(source_suffixes):
                    pending.append(dependency)
    # This directory contains licensed local playback clips, not reference media.
    for path in (ROOT / 'assets/audio').rglob('*'):
        if path.is_file() and path.suffix.lower() in {'.wav', '.ogg'}:
            paths.add('res://' + path.relative_to(ROOT).as_posix())
    return sorted(path for path in paths if runtime_selection(path))


def runtime_selection(path):
    # The Standard template cannot compile the .NET balloon examples. Loading
    # the addon editor itself here also recurses into its code editor scene.
    # Keep the runtime nodes and the lowercase GDScript sample balloons.
    if path.startswith("res://addons/phantom_camera/examples/"):
        return False
    addon = "res://addons/dialogue_manager/"
    if not path.startswith(addon):
        return True
    name = path[len(addon):]
    # DMSettings preloads test_scene.tscn even outside the editor.
    return not (name.startswith(("views/", "components/"))
                or name.endswith("_plugin.gd") or name in {
                    "plugin.gd", "example_balloon/ExampleBalloon.tscn",
                    "example_balloon/SmallExampleBalloon.tscn",
                    "nodes/dialogue_label/DialogueLabel.tscn",
                })


def refreshed_source(source):
    """Return a refreshed preset without touching the shared file (also for QA)."""
    source = source.replace('\r\n', '\n')
    existing = re.findall(r'^export_files=PackedStringArray\((.*)\)$', source, re.M)
    if len(existing) != 1:
        raise ValueError('Expected exactly one export selection.')
    paths = selection(re.findall(r'"(res://[^"\n]+)"', existing[0]))
    line = 'export_files=PackedStringArray(' + ', '.join(json.dumps(x) for x in paths) + ')'
    source, count = re.subn(r'^export_files=.*$', lambda _: line, source, flags=re.M)
    if count != 1:
        raise ValueError('Expected exactly one export selection.')
    includes = 'data/rebuild/*.json,assets/faefever_v2/manifest.json,assets/faefever_v2/characters/courier_walk_regions.json,assets/faefever_v2/characters/courier_video_provenance_20261017.json,assets/fonts/OFL.txt,assets/fonts/Caveat-OFL.txt,assets/fonts/DynaPuff-OFL.txt,assets/fonts/LilitaOne-OFL.txt,assets/fonts/NotoSansSC-OFL.txt,assets/fonts/ChillRoundF-OFL.txt,assets/fonts/ZCOOLKuaiLe-OFL.txt,assets/fonts/settings-font-provenance.json,assets/audio/foley/WATER_CC0.txt,assets/audio/foley/water-provenance.json,assets/audio/foley/KENNEY_CC0.txt,assets/audio/SETTINGS_MUSIC_CC0.txt,assets/audio/settings-music-provenance.json,third_party/webgl-water/LICENSE-MIT.txt,third_party/webgl-water/upstream.json,assets/faefever_v2/ui/settings_pdf_20261017/provenance.json'
    current_includes = re.findall(r'^include_filter="([^"]*)"$', source, re.M)
    if len(current_includes) != 1:
        raise ValueError('Expected exactly one include filter.')
    # Preserve the exact current raw-file patterns, including dialogue, source
    # panoramas, masks and original animation frames. Add only exact include
    # dependencies discovered from runtime source; never broaden to assets/*.
    patterns = [x.strip() for x in (current_includes[0] + ',' + includes).split(',') if x.strip() and x.strip() != 'modules/restaurant/*']
    patterns.extend(['addons/phantom_camera/LICENSE', 'addons/dialogue_manager/LICENSE', 'data/dialogue/chef_zh.dialogue', 'data/dialogue/chef_en.dialogue'])
    patterns.extend(path[6:] for path in paths if path.endswith('.gdshaderinc'))
    patterns.append('data/dialogue/supplied_20261116.json')
    patterns.extend(['data/campaign/inspection_pages.json', 'data/campaign/attic_manuscripts.json', 'data/campaign/grandma_photos.json'])
    patterns.append('assets/audio/story/MUSIC_CARD_CREDITS.txt')
    patterns.extend(path.relative_to(ROOT).as_posix() for path in (ROOT / 'modules/restaurant').rglob('*')
                    if path.is_file() and path.suffix.lower() in {'.json', '.txt'})
    patterns.extend(['data/campaign/grandma_journal/p*.json',
                     'assets/authoring/grandma_journal_20261205/source_licenses.json'])
    patterns.append('assets/authoring/campaign_mail_20261204/catalog.json')
    patterns.extend(['assets/authoring/cast_20261119/*.png', 'assets/authoring/cast_20261119/provenance.json'])
    # Preserve the exact user-derived movie/soundtrack bytes as raw runtime files.
    patterns.extend(['assets/authoring/opening_20261204/solmere_opening.ogv',
                     'assets/authoring/opening_20261204/solmere_opening_playback.ogv',
                     'assets/authoring/opening_20261204/solmere_opening_embedded_audio.ogg'])
    patterns.extend('assets/authoring/grandmother_letter/' + role + '.png' for role in ('closed', 'opened', 'sheet', 'cord_layers'))
    patterns.extend(['data/campaign/five_days.json', 'data/campaign/presentation.json', 'assets/authoring/letter01_20261004/envelope_back.png'])
    patterns.extend(['assets/fonts/handwriting/*.txt', 'assets/fonts/handwriting/provenance.json'])
    # The letter font is loaded from its original bytes, including in updates.
    patterns.extend(['assets/fonts/grandma_20261205/*.ttf', 'assets/fonts/grandma_20261205/*.txt', 'assets/fonts/grandma_20261205/*.json'])
    patterns.extend(['assets/observatory_20261207/*.jpg', 'assets/observatory_20261207/*.json',
                     'assets/observatory_20261207/*.md', 'data/observatory/*.json'])
    patterns.append('assets/authoring/courier_walk_20261110/walk.json')
    patterns.append('assets/authoring/courier_walk_20261110/runtime_registration.json')
    patterns.extend(['assets/authoring/post_office_20261116/room_pair.png', 'assets/authoring/post_office_20261116/provenance.json'])
    patterns.extend(['assets/authoring/post_office_20261116/postcards/cards.json', 'assets/authoring/post_office_20261116/postcards/*.png'])
    patterns.extend('assets/authoring/courier_walk_20261110/walk_%02d.png' % i for i in range(12))
    patterns.extend(['assets/authoring/neighbours_20261109/naonao.png', 'assets/authoring/neighbours_20261109/food_truck_guest.png', 'assets/authoring/neighbours_20261109/provenance.json'])
    includes = ','.join(dict.fromkeys(patterns))
    source = re.sub(r'^include_filter=.*$', lambda _: 'include_filter="' + includes + '"', source, flags=re.M)
    exclusions = 'specification/*,docs/*,tools/*,tests/*,test-results/*,work/*,artifacts/*,local-data/*,builds/*,assets/authoring/grandma_journal_20261205/sources/*,*.psd,assets/locked_user/*,assets/display_user/*,assets/generated/*,assets/characters/*,assets/reference_gate/*,scripts/reference_gate/*,scenes/reference_fidelity_prototype.tscn*,scripts/rebuild/post_office_room.gd*,scripts/rebuild/title_screen.gd*,scripts/main.gd*,scripts/core/*,scenes/main.tscn*,data/game.json'
    current_exclusions = re.findall(r'^exclude_filter="([^"]*)"$', source, re.M)
    if len(current_exclusions) != 1:
        raise ValueError('Expected exactly one exclude filter.')
    exclusions = ','.join(dict.fromkeys(
        x.strip() for x in (current_exclusions[0] + ',' + exclusions).split(',')
        if x.strip() and x.strip() != 'assets/display_user/*'))
    # Only the specifically adopted cover may pass build.ps1's display_user
    # audit. A blanket folder exclusion would also remove that authorized file.
    source = re.sub(r'^exclude_filter=.*$', lambda _: 'exclude_filter="' + exclusions + '"', source, flags=re.M)
    return source, paths


def main():
    preset = ROOT / 'export_presets.cfg'
    source, paths = refreshed_source(preset.read_text(encoding='utf-8-sig'))
    # Leave the last usable selection in place if the disk fills during export.
    if preset.read_text(encoding='utf-8-sig') != source:
        with NamedTemporaryFile(dir=preset.parent, prefix='export-selection-', delete=False) as handle:
            temporary = Path(handle.name)
        try:
            temporary.write_text(source, encoding='utf-8')
            temporary.replace(preset)
        finally:
            temporary.unlink(missing_ok=True)
    print(f'Selected {len(paths)} resources from reviewed art, explicit courier-video override, current entry, fonts and licensed audio.')
    print('This updates packaging scope only; it does not prove all runtime roles are present or playable.')


if __name__ == '__main__':
    main()
