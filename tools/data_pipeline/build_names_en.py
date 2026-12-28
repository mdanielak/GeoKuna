#!/usr/bin/env python3
"""English names, capitals and capital notes of all areas, for the PL/EN switch.

Usage: build_names_en.py (--check | --build --src DIR)
DIR holds three pinned Natural Earth 5.1.2 files, the same ones as in
build_map.py and build_subdivisions.py. Names come from
NAME_EN / name_en. Every departure from them is listed below with the source
value it replaces, so a new source version cannot change it unnoticed. Keys
are the area ids: the learner's progress does not depend on the language.
--check is offline.
"""
import argparse
import hashlib
import json
import re
import unicodedata
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CONTENT = ROOT / 'assets/content'
OUTPUT = CONTENT / 'names_en.json'
BASE = 'https://raw.githubusercontent.com/nvkelso/natural-earth-vector/v5.1.2/geojson/'
SOURCES = {
    'countries': ('ne_50m_admin_0_countries.geojson',
                  '3e458fc036ad0a66411f2c1e6cac49c5d7bfb81cb1123bc513b22511a2b7fdeb'),
    'admin1': ('ne_10m_admin_1_states_provinces.geojson',
               '22d0e3ad85eb3e27f17cabf8ba2d50e554fbc27a87796ff891d958185da62fb5'),
    'places': ('ne_10m_populated_places.geojson',
               '9b8e3de09048ef00dfc70357dbb9fa324493f214b5e0ae4daf1aa79a8d10116b'),
}
# Area (Continent enum name) -> folder of its packs.
AREAS = {'europe': '', 'africa': 'africa', 'asia': 'asia', 'northAmerica': 'northAmerica',
         'southAmerica': 'southAmerica', 'oceania': 'oceania', 'poland': 'poland', 'usa': 'usa'}
# id: (Natural Earth value, name used here). Short everyday names; Czechia is
# the short name registered with the UN since 2016.
NAMES = {
    'CHN': ("People's Republic of China", 'China'),
    'USA': ('United States of America', 'United States'),
    'FSM': ('Federated States of Micronesia', 'Micronesia'),
    'GMB': ('The Gambia', 'Gambia'),
    'BHS': ('The Bahamas', 'Bahamas'),
    'CZE': ('Czech Republic', 'Czechia'),
}
# Other full names in common use that must count as the right answer. No
# two-letter codes: one typo is allowed, so "UK" would accept almost anything.
ALIASES = {
    'CZE': ['Czech Republic'], 'TUR': ['Türkiye'], 'NLD': ['Holland'], 'VAT': ['Vatican'],
    'GBR': ['Great Britain'], 'COD': ['DR Congo', 'Congo-Kinshasa'],
    'COG': ['Congo', 'Congo-Brazzaville'], 'CPV': ['Cabo Verde'], 'CIV': ["Côte d'Ivoire"],
    'SWZ': ['Swaziland'], 'MMR': ['Burma'], 'TLS': ['Timor-Leste'], 'ARE': ['UAE'],
    'USA': ['United States of America', 'USA'], 'FSM': ['Federated States of Micronesia'],
    'KNA': ['St. Kitts and Nevis'], 'LCA': ['St. Lucia'], 'VCT': ['St. Vincent and the Grenadines'],
}
# Names used with „the” in a sentence: "Where is the Netherlands?".
ARTICLE = {'NLD', 'GBR', 'GMB', 'COD', 'COG', 'CAF', 'COM', 'SYC', 'PHL', 'MDV', 'ARE', 'BHS',
           'DOM', 'USA', 'MHL', 'SLB'}
# "Where are the Maldives?"
PLURAL = {'COM', 'SYC', 'PHL', 'MDV', 'BHS', 'MHL', 'SLB'}
# States that share their name with a better known city.
STATE_QUESTION = {'US-WA', 'US-NY'}
# The places file has another code for South Sudan than the countries file.
PLACE_CODES = {'SDS': 'SSD'}
# id: (Natural Earth value or None, name used here, other accepted names).
CAPITALS = {
    'KAZ': ('Nur-Sultan', 'Astana', []),                 # renamed back in 2022
    'BDI': ('Bujumbura', 'Gitega', []),                  # as in the bundled pack
    'GNQ': ('Malabo', 'Ciudad de la Paz', []),           # as in the bundled pack
    'PLW': ('Melekeok', 'Ngerulmud', []),                # as in the bundled pack
    'NRU': (None, 'Yaren', []),
    'PSX': (None, 'Ramallah', []),                       # two region capitals in the source
    # The bundled pack names the seat of government on the atoll; English
    # sources (and our English facts for Majuro) usually name the atoll.
    'KIR': ('South Tarawa', 'Bairiki', ['South Tarawa', 'Tarawa']),
    'TUV': ('Funafuti', 'Vaiaku', ['Funafuti']),
    'MHL': ('Majuro', 'Majuro', ['Delap']),
    'USA': ('Washington', 'Washington', ['Washington, D.C.', 'Washington DC']),
    'ATG': ("Saint John's", "St. John's", ["Saint John's"]),
    'GRD': ("St. George's", "St. George's", ["Saint George's"]),
    'LKA': ('Sri Jayawardenepura Kotte', 'Sri Jayawardenepura Kotte', ['Kotte']),
    'US-MN': ('Saint Paul', 'Saint Paul', ['St. Paul']),
    'PL-08': (None, 'Gorzów Wielkopolski', []),
}

# English questions and notes for the capitals that need more than "Capital?".
# Disputed cases stay as neutral as the Polish ones.
PROMPTS = {
    'NLD': 'What is the constitutional capital of this country?',
    'CHE': 'Which city is the seat of the federal authorities?',
    'BEN': 'What is the official capital of Benin?',
    'BDI': 'What is the capital of Burundi?',
    'SWZ': 'Where is the seat of the administration?',
    'GNQ': 'What is the capital of Equatorial Guinea?',
    'ZAF': 'Where is the seat of the executive?',
    'CIV': 'What is the official capital of Ivory Coast?',
    'IDN': 'What is the capital of Indonesia?',
    'ISR': "Where is the seat of Israel's authorities?",
    'YEM': 'What is the constitutional capital of Yemen?',
    'PSX': 'Where is the temporary seat of the Palestinian authorities?',
    'TWN': "Where is the seat of Taiwan's authorities?",
    'LKA': 'What is the official capital of Sri Lanka?',
}
NOTES = {
    'NLD': 'The capital is Amsterdam. The Hague is the seat of the government and parliament.',
    'CHE': 'Bern serves as the capital of Switzerland; officially it is called the federal city.',
    'BEN': 'Porto-Novo is the capital; the government offices are in Cotonou.',
    'BDI': 'The capital is Gitega; Bujumbura remains the main economic centre.',
    'SWZ': 'Mbabane is the seat of the administration; Lobamba is the seat of the king and parliament.',
    'GNQ': 'The capital has been Ciudad de la Paz since January 2026; before that it was Malabo.',
    'ZAF': 'Pretoria is the seat of the executive; parliament sits in Cape Town, and the Supreme Court '
           'of Appeal in Bloemfontein.',
    'CIV': 'Yamoussoukro is the capital; the seat of government is in Abidjan.',
    'IDN': "Jakarta remains the capital according to the updated list of Poland's geographical names "
           'commission (KSNG); the move to Nusantara is under way.',
    'ISR': 'Israel designates Jerusalem as its capital. The status of Jerusalem remains disputed; the UN '
           "does not recognise it as Israel's capital.",
    'YEM': 'Sanaa is the constitutional capital. The current political situation and the seat of the '
           'authorities remain complex.',
    'PSX': 'Ramallah is the temporary seat of the Palestinian authorities; the final status of the '
           'territory and of Jerusalem is disputed.',
    'TWN': 'Taiwan is an area with a special international status; including it in the quiz does not '
           'settle that status.',
    'LKA': 'Sri Jayawardenepura Kotte is the capital; the seat of government is in Colombo.',
}
# Polish regions with two seats: the voivode's city, then the assembly's.
SPLIT_SEAT = ('Two cities share the authorities of this region: the governor (voivode) sits in {}, '
              'the regional assembly in {}. Both answers are correct.')

# English facts skip areas that are still to come in the series. Besides the
# names, these beginnings of words give an area away: "French", "Dutch".
MENTIONS = {
    'FRA': ['French'], 'CHE': ['Swiss'], 'ESP': ['Spanish', 'Spaniard'], 'POL': ['Polish', 'Poles'],
    'HRV': ['Croat'], 'GBR': ['Britain', 'British', 'England', 'English', 'Scot', 'Wales', 'Welsh'],
    'NLD': ['Dutch'], 'DNK': ['Danish', 'Danes'], 'FIN': ['Finnish', 'Finns'], 'SWE': ['Swedish', 'Swedes'],
    'IRL': ['Irish'], 'NOR': ['Norwegian'], 'ITA': ['Italian'], 'GRC': ['Greek'], 'PRT': ['Portuguese'],
    'TUR': ['Turkish', 'Turks'], 'CZE': ['Czech'], 'SVK': ['Slovak'], 'SVN': ['Slovene'], 'SRB': ['Serb'],
    'CYP': ['Cypriot'], 'MLT': ['Maltese'], 'BEL': ['Belgian'], 'MCO': ['Monégasque', 'Monegasque'],
    'MNE': ['Montenegrin'], 'MAR': ['Moroccan'], 'CIV': ['Ivorian'], 'SWZ': ['Swazi'], 'MDG': ['Malagasy'],
    'SOM': ['Somali'], 'MOZ': ['Mozambican'], 'LSO': ['Basotho'], 'MUS': ['Mauritian'],
    'CHN': ['Chinese'], 'THA': ['Thai'], 'PHL': ['Philippine', 'Filipin'], 'KAZ': ['Kazakh'],
    'KGZ': ['Kyrgyz'], 'TJK': ['Tajik'], 'TKM': ['Turkmen'], 'UZB': ['Uzbek'], 'AFG': ['Afghan'],
    'ARE': ['Emirat'], 'MMR': ['Burmese'], 'LBN': ['Lebanese'], 'LAO': ['Laotian'], 'MDV': ['Maldiv'],
    'MYS': ['Malay'], 'PSX': ['Palestin'], 'PER': ['Peruvian'], 'CAN': ['Canadian'], 'MEX': ['Mexican'],
    'USA': ['American'], 'PL-02': ['Lower Silesia'], 'PL-04': ['Kuyavia', 'Pomerania'],
    'PL-12': ['Małopolska', 'Lesser Poland'], 'PL-14': ['Masovia', 'Mazovia'], 'PL-20': ['Podlasie'],
    'PL-22': ['Pomerania'], 'PL-24': ['Silesia'], 'PL-28': ['Warmia', 'Masuria'],
    'PL-30': ['Wielkopolska', 'Greater Poland'], 'PL-32': ['Pomerania'],
}
# Words of longer names that say nothing on their own.
GENERIC = {'United', 'States', 'Kingdom', 'Republic', 'Democratic', 'Central', 'North', 'South', 'West',
           'East', 'Saint', 'Islands', 'Island', 'Equatorial', 'Arab', 'African', 'Africa', 'Coast', 'City',
           'State', 'America', 'Federated', 'Great', 'Greater', 'Lesser', 'Lower', 'Poland', 'Holy'}


def norm(text):
    text = unicodedata.normalize('NFKD', (text or '').casefold())
    return ' '.join(''.join(c for c in text if not unicodedata.combining(c))
                    .replace('-', ' ').replace('’', "'").split())


def mentions(area_id, entry):
    """Beginnings of words (case matters) that reveal the area in a fact."""
    found = []
    for name in [entry['name'], *entry['aliases']]:
        name = name.removesuffix(' Voivodeship')
        words = re.split(r'[ -]', name)
        found += [name] if len(words) == 1 else [name, *(w for w in words if len(w) > 3 and w not in GENERIC)]
    # "Germany" also stands for "German", "Belgium" does not for "Belgian" (listed above).
    found = [w[:-1] if len(w) > 5 and w[-1] in 'aey' else w for w in found] + MENTIONS.get(area_id, [])
    # A longer beginning adds nothing to a shorter one.
    return sorted(w for w in set(found) if not any(w != o and w.startswith(o) for o in found))


def pack(area, name):
    return json.loads((CONTENT / AREAS[area] / f'{name}.json').read_text(encoding='utf-8'))[name]


def load(src):
    out = {}
    for key, (name, digest) in SOURCES.items():
        data = (src / name).read_bytes()
        assert hashlib.sha256(data).hexdigest() == digest, name
        out[key] = [f['properties'] for f in json.loads(data)['features']]
    return out


def capital(area_id, bundled, places, state=None):
    accepted = {norm(n) for n in [bundled['name'], *bundled['aliases']]}
    if state:
        hits = [p for p in places if p['ADM0_A3'] == 'USA' and p['FEATURECLA'] == 'Admin-1 capital'
                and p['ADM1NAME'] == state]
    elif area_id.startswith('PL-'):
        hits = [p for p in places if p['ADM0_A3'] == 'POL' and p['FEATURECLA'] in
                ('Admin-0 capital', 'Admin-1 capital') and norm(p['NAME_PL']) in accepted]
    else:
        hits = [p for p in places if p['ADM0_A3'] == PLACE_CODES.get(area_id, area_id)
                and p['FEATURECLA'].startswith('Admin-0 capital')]
        if len(hits) > 1:
            hits = [p for p in hits if accepted & {norm(p[k]) for k in ('NAME_PL', 'NAME', 'NAME_EN')}]
    found = {p['NAME_EN'] for p in hits}
    if area_id in CAPITALS:
        source, name, aliases = CAPITALS[area_id]
        assert source is None or source in found, (area_id, found)
        return name, aliases
    # Everywhere else the source must name the very city of the bundled pack.
    match = [p for p in hits if accepted & {norm(p[k]) for k in ('NAME_PL', 'NAME', 'NAME_EN', 'NAMEASCII')}]
    assert len(match) == 1, (area_id, found, bundled['name'])
    return match[0]['NAME_EN'], []


def build(src):
    data = load(src)
    countries = {p['ADM0_A3']: p for p in data['countries']}
    states = {p['iso_3166_2']: p for p in data['admin1'] if p['adm0_a3'] == 'USA'}
    # Natural Earth has the letter codes, the packs the TERYT ones: join by the Polish name.
    polish = {norm(p['name_pl']).removeprefix('wojewodztwo ').replace('ł', 'l'): p
              for p in data['admin1'] if p['adm0_a3'] == 'POL'}
    areas = {}
    for area in AREAS:
        capitals = {c['country_id']: c for c in pack(area, 'capitals')}
        areas[area] = {}
        for item in pack(area, 'countries'):
            area_id, state, aliases, question = item['id'], None, list(ALIASES.get(item['id'], [])), None
            if area == 'poland':
                # English readers meet the Polish forms on signs and in our facts;
                # the translated ones ("Masovian") count as answers too.
                source = polish[norm(item['name']).replace('ł', 'l')]
                name = '-'.join(part[0].upper() + part[1:] for part in item['name'].split('-'))
                question = f'{name} Voivodeship'
                forms = dict.fromkeys([name, source['name_en'].removesuffix(' Voivodeship'), source['name']])
                aliases = [n for form in forms for n in (form, f'{form} Voivodeship') if n != name]
            elif area == 'usa':
                name = states[area_id]['name_en']
                state = states[area_id]['name']
                question = f'the state of {name}' if area_id in STATE_QUESTION else None
            else:
                name = countries[area_id]['NAME_EN']
                if area_id in NAMES:
                    expected, chosen = NAMES[area_id]
                    assert name == expected, (area_id, name)
                    name = chosen
                question = f'the {name}' if area_id in ARTICLE else None
            seat, seat_aliases = capital(area_id, capitals[area_id], data['places'], state)
            if area == 'poland':
                # Both seats of a split region stay correct.
                seat_aliases = capitals[area_id]['aliases']
            entry = {'name': name, 'aliases': aliases, 'question_name': question,
                     'plural': area_id in PLURAL, 'capital': seat, 'capital_aliases': seat_aliases,
                     'capital_prompt': PROMPTS.get(area_id), 'capital_note': NOTES.get(area_id)}
            if area == 'poland' and 'note' in capitals[area_id]:
                entry['capital_note'] = SPLIT_SEAT.format(seat, seat_aliases[0])
            entry['mentions'] = mentions(area_id, entry)
            areas[area][area_id] = {k: v for k, v in entry.items() if v}
    used = {i for by_id in areas.values() for i in by_id}
    for table in (NAMES, ALIASES, ARTICLE, PLURAL, STATE_QUESTION, CAPITALS, PROMPTS, NOTES, MENTIONS):
        assert set(table) <= used, set(table) - used
    lines = [f'  "version": "names-en-0.3.0",\n  "license": "Public domain",\n  "sources": '
             + json.dumps([{'url': BASE + n, 'sha256': d} for n, d in SOURCES.values()])]
    body = ',\n'.join(f'    {json.dumps(area)}: {{\n' + ',\n'.join(
        f'      {json.dumps(i)}: {json.dumps(e, ensure_ascii=False)}' for i, e in by_id.items()) + '\n    }'
        for area, by_id in areas.items())
    OUTPUT.write_text('{\n' + lines[0] + ',\n  "areas": {\n' + body + '\n  }\n}\n',
                      encoding='utf-8', newline='\n')
    check()


def unique(area, names, polish):
    """An English answer never equals the answer for another area, in either language."""
    owner = {}
    for source in (polish, names):
        for area_id, answers in source.items():
            for answer in answers:
                assert answer == answer.strip() and answer, (area, area_id, answer)
                assert owner.setdefault(norm(answer), area_id) == area_id, (area, area_id, answer)


def check():
    data = json.loads(OUTPUT.read_text(encoding='utf-8'))
    assert [(s['url'], s['sha256']) for s in data['sources']] == [(BASE + n, d) for n, d in SOURCES.values()]
    assert list(data['areas']) == list(AREAS)
    seen = {}
    for area, by_id in data['areas'].items():
        countries = {c['id']: c for c in pack(area, 'countries')}
        capitals = {c['country_id']: c for c in pack(area, 'capitals')}
        assert set(by_id) == set(countries) == set(capitals), area
        unique(area, {i: [e['name'], *e.get('aliases', [])] for i, e in by_id.items()},
               {i: [c['name']] for i, c in countries.items()})
        unique(area, {i: [e['capital'], *e.get('capital_aliases', [])] for i, e in by_id.items()},
               {i: [c['name'], *c['aliases']] for i, c in capitals.items()})
        for area_id, entry in by_id.items():
            assert entry['name'] in entry.get('question_name', entry['name']), (area, area_id)
            assert entry['mentions'] == mentions(area_id, {'aliases': [], **entry}), area_id
            for key in ('prompt', 'note'):
                assert (key in capitals[area_id]) == (f'capital_{key}' in entry), (area_id, key)
            assert not entry.get('capital_prompt') or entry['capital_prompt'].endswith('?'), area_id
            assert seen.setdefault(area_id, entry) == entry, area_id  # Cyprus, Turkey, Russia
    names = data['areas']
    assert names['europe']['POL'] == {'name': 'Poland', 'capital': 'Warsaw', 'mentions': ['Poland', 'Poles', 'Polish']}
    for entry in names['poland'].values():  # every form counts, with and without „Voivodeship”
        answers = {entry['name'], *entry['aliases']}
        assert {f"{n.removesuffix(' Voivodeship')} Voivodeship" for n in answers} <= answers, entry
    assert {'Mazowieckie Voivodeship', 'Masovian', 'Masovian Voivodeship'} <= set(names['poland']['PL-14']['aliases'])
    assert names['usa']['US-CA']['capital'] == 'Sacramento'
    print(f"OK: {sum(map(len, names.values()))} English area and capital names, provenance")


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument('--check', action='store_true')
    group.add_argument('--build', action='store_true')
    parser.add_argument('--src', type=Path)
    args = parser.parse_args()
    if args.check:
        check()
    elif args.src:
        build(args.src)
    else:
        parser.error('--build requires --src')
