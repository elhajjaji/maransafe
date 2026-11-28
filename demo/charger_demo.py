#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 AbdERRAHMAN EL HAJJAJI
# SPDX-License-Identifier: Apache-2.0
"""Jeu de données de démonstration : remplit le tableau de bord avec 14 jours d'activité inventée.

Pour essayer MaranSafe (ou vérifier une image) sans attendre que de vraies sessions produisent des statistiques.
Tout est fictif et produit par ce script : aucun vrai enfant, aucune vraie navigation.

    docker cp demo/charger_demo.py maransafe-parents:/tmp/
    docker exec maransafe-parents python3 /tmp/charger_demo.py            # charge la démonstration
    docker exec maransafe-parents python3 /tmp/charger_demo.py --effacer  # la retire

- Comptes : ceux qui existent déjà (par défaut driss, paul et carole, créés par MARANSAFE_USERS).
- Règles : planning d'école et temps d'écran pour le premier compte, YouTube limité à 30 minutes pour tous.
  Les règles d'avant sont gardées dans controle.json.avant-demo et remises par --effacer.
- Sécurité : refuse de tourner si des statistiques existent déjà (vraie installation), sauf avec --force.
  --effacer ne retire que les lignes marquées par ce script.
"""
import json, os, random, shutil, sys
from datetime import datetime, timedelta

sys.path.insert(0, "/app")
import logique as l          # noqa: E402

JOURS = 14
MARQUE = "demo"              # table « demo » de stats.db : présente = jeu de démonstration chargé
SAUVE = l.RULES + ".avant-demo"

# application, poids, titres de fenêtre possibles
APPLIS = [
    ("Firefox", 40, None),
    ("GCompris", 16, ["GCompris"]),
    ("Tux Paint", 12, ["Tux Paint"]),
    ("LibreOffice", 14, ["expose-volcans.odt - LibreOffice Writer", "tables-multiplication.ods - LibreOffice Calc"]),
    ("Thonny", 12, ["Thonny - /home/demo/tortue.py", "Thonny - /home/demo/devinette.py"]),
    ("Fichiers", 6, ["Documents - Thunar"]),
]
# clé de site suivi (ou None), poids, titres d'onglet
PAGES = [
    ("site:youtube", 30, ["Les volcans expliqués aux enfants - YouTube", "Apprendre à dessiner un chat - YouTube"]),
    (None, 30, ["Volcan — Wikipédia", "Système solaire — Wikipédia"]),
    (None, 20, ["Exercices de fractions CM2", "Conjugaison : le passé composé"]),
    ("site:jeux", 12, ["Poki - Jeux en ligne gratuits"]),
    (None, 8, ["Scratch - Imagine, Programme, Partage"]),
]


def effacer(c):
    if not c.execute("SELECT name FROM sqlite_master WHERE name=?", (MARQUE,)).fetchone():
        print("Aucun jeu de démonstration chargé.")
        return
    debut, fin = c.execute(f"SELECT debut, fin FROM {MARQUE}").fetchone()
    for t in ("usage", "titles", "sites"):
        c.execute(f"DELETE FROM {t} WHERE day>=? AND day<=?", (debut, fin))
    c.execute("DELETE FROM events WHERE ts>=? AND ts<=?", (debut, fin + "T99"))
    c.execute("DELETE FROM segments WHERE start>=? AND start<=?", (debut, fin + "T99"))
    c.execute("DELETE FROM ressources WHERE hour>=? AND hour<=?", (debut, fin + "T99"))
    c.execute(f"DROP TABLE {MARQUE}")
    c.commit()
    if os.path.isfile(SAUVE):
        with l.lock:
            shutil.copyfile(SAUVE, l.RULES)
        os.remove(SAUVE)
    print("Jeu de démonstration retiré, règles d'avant remises.")


def regles(users):
    data = l.load_rules()
    if not os.path.isfile(SAUVE):
        with open(SAUVE, "w") as f:
            json.dump(data, f)
    data[l.ALL]["internet"] = "filtre"
    data[l.ALL]["regles"] = [{"cle": "site:youtube", "mode": "limiter", "minutes": 30},
                             {"cle": "site:tiktok", "mode": "bloquer", "minutes": 0},
                             {"cle": "site:reseaux", "mode": "bloquer", "minutes": 0}]
    # premier compte : nuit fermée (rouge), journée restreinte (orange), fin d'après-midi libre (vert)
    ecole = "R" * 14 + "O" * 18 + "V" * 8 + "R" * 8                 # 48 demi-heures : 7 h, 16 h, 20 h
    repos = "R" * 16 + "V" * 26 + "R" * 6                           # week-end : 8 h - 21 h
    u = users[0]
    data[u]["grille"] = {str(i): (ecole if i < 5 else repos) for i in range(7)}
    data[u]["quota"] = {str(i): (90 if i < 5 else 150) for i in range(7)}
    with l.lock:
        l.save_rules(data)


def tirer(rnd, choix):
    return rnd.choices(choix, weights=[x[1] for x in choix])[0]


def charger(c, users):
    rnd = random.Random(2026)
    hier = datetime.now().replace(hour=0, minute=0, second=0, microsecond=0) - timedelta(days=1)
    jours = [hier - timedelta(days=i) for i in range(JOURS - 1, -1, -1)]
    c.execute(f"CREATE TABLE {MARQUE}(debut TEXT, fin TEXT)")
    c.execute(f"INSERT INTO {MARQUE} VALUES(?,?)", (jours[0].date().isoformat(), jours[-1].date().isoformat()))
    for n, u in enumerate(users):
        disque = 180.0 + 60 * n
        for j in jours:
            day, weekend = j.date().isoformat(), j.weekday() >= 5
            t = j + timedelta(hours=10 if weekend else 16, minutes=rnd.randint(0, 40) + 7 * n)
            reste = rnd.randint(80, 170) if weekend else rnd.randint(35, 100)       # minutes d'écran du jour
            c.execute("INSERT INTO events VALUES(?,?,?,?)", (t.isoformat(timespec="seconds"), u, "Accès complet", "selon le planning"))
            par_heure = {}
            while reste > 0:
                duree = min(reste, rnd.randint(4, 30))
                app, _, titres = tirer(rnd, APPLIS)
                site = None
                if app == "Firefox":
                    site, _, titres = tirer(rnd, PAGES)
                titre = rnd.choice(titres) + (" — Mozilla Firefox" if app == "Firefox" else "")
                sec = duree * 60
                fin = t + timedelta(seconds=sec)
                l.add(c, "usage", {"day": day, "user": u, "app": app}, sec)
                l.add(c, "titles", {"day": day, "user": u, "app": app, "title": titre}, sec)
                if site:
                    l.add(c, "sites", {"day": day, "user": u, "cle": site}, sec)
                c.execute("INSERT INTO segments(user, app, title, site, start, end) VALUES(?,?,?,?,?,?)",
                          (u, app, titre, site, t.isoformat(timespec="seconds"), fin.isoformat(timespec="seconds")))
                h = t.strftime("%Y-%m-%dT%H")
                par_heure[h] = par_heure.get(h, 0) + sec
                t, reste = fin, reste - duree
                if reste > 0 and rnd.random() < 0.25:                               # petite pause loin de l'écran
                    p = rnd.randint(2, 12) * 60
                    l.add(c, "usage", {"day": day, "user": u, "app": l.IDLE}, p)
                    c.execute("INSERT INTO segments(user, app, title, site, start, end) VALUES(?,?,?,?,?,?)",
                              (u, l.IDLE, "", None, t.isoformat(timespec="seconds"), (t + timedelta(seconds=p)).isoformat(timespec="seconds")))
                    t += timedelta(seconds=p)
            if rnd.random() < 0.3:
                c.execute("INSERT INTO events VALUES(?,?,?,?)", (t.isoformat(timespec="seconds"), u, "limite atteinte", "YouTube"))
            disque += rnd.uniform(0, 12)
            for h, sec in par_heure.items():
                releves = max(1, sec // l.TICK)
                mem = rnd.uniform(450, 1100)
                c.execute("INSERT OR REPLACE INTO ressources(hour, user, cpu, mem_sum, mem_max, n, net_in, net_out, disk) VALUES(?,?,?,?,?,?,?,?,?)",
                          (h, u, sec * rnd.uniform(0.08, 0.35), mem * releves, mem * rnd.uniform(1.1, 1.5), releves,
                           int(sec * rnd.uniform(20e3, 250e3)), int(sec * rnd.uniform(1e3, 12e3)), round(disque, 1)))
    c.commit()


def main():
    l.load_accounts()
    users = list(l.USERS)
    c = l.db()
    try:
        if "--effacer" in sys.argv:
            return effacer(c)
        if not users:
            sys.exit("Aucun compte enfant : créez-en un dans le tableau de bord (ou via MARANSAFE_USERS), puis relancez.")
        if c.execute("SELECT name FROM sqlite_master WHERE name=?", (MARQUE,)).fetchone():
            sys.exit("Jeu de démonstration déjà chargé (--effacer pour le retirer).")
        if c.execute("SELECT COUNT(*) FROM usage").fetchone()[0] > 20 and "--force" not in sys.argv:
            sys.exit("Des statistiques existent déjà : ceci ressemble à une vraie installation. Rien n'a été modifié "
                     "(--force pour charger quand même).")
        regles(users)
        charger(c, users)
        print(f"Jeu de démonstration chargé : {JOURS} jours d'activité fictive pour {', '.join(users)}.")
        print("Ouvrez le tableau de bord, page Statistiques.")
    finally:
        c.close()


if __name__ == "__main__":
    main()
