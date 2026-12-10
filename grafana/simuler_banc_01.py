"""Alimente Historique avec 30 lots fictifs sur cinq minutes."""

import argparse
import json
import subprocess
import sys
import time


PREFIXE = "insa/lyon/ge_isip/banc_01/"
INTERVALLE = 10
NOMBRE_LOTS = 30


def lot(numero, etat_marche):
    automatique = numero >= 13
    en_marche = 2 <= numero <= 9 or 14 <= numero <= 24
    nouveau_produit = numero >= 12
    cadence_manuelle = 850 + 40 * max(0, min(numero - 3, 5))
    cadence_auto = 1500 + 50 * max(0, min(numero - 15, 7))
    consigne = (cadence_auto if automatique else cadence_manuelle) if en_marche else 0
    facteur = {2: 0.55, 3: 0.85, 9: 0.7, 14: 0.55, 15: 0.85, 24: 0.7}.get(numero, 0.99)
    vitesse_1 = round(consigne * facteur)
    vitesse_2 = round(consigne * facteur * 0.98)
    transfert = max(0, min(numero - 13, 11)) if nouveau_produit else max(0, min(numero - 1, 8))
    rayon_1 = (118 if nouveau_produit else 126) - 0.55 * transfert
    rayon_2 = (91 if nouveau_produit else 85) + 0.69 * transfert
    valeurs = {
        "etat_machine": etat_marche if en_marche else "STOP",
        "entrees_physiques/btn_on": numero == 2,
        "entrees_physiques/btn_off": numero == 10,
        "entrees_physiques/btn_au": numero == 25,
        "entrees_physiques/btn_acq": numero == 28,
        "entrees_physiques/auto_manu": automatique,
        "entrees_physiques/porte_ouverte_1": numero == 11,
        "entrees_physiques/porte_ouverte_2": numero == 12,
        "entrees_physiques/pedale": en_marche and not automatique,
        "entrees_ihm/commandes_generales/auto_manu": numero >= 12,
        "entrees_ihm/commandes_generales/btn_au_ihm": numero == 26,
        "entrees_ihm/commandes_generales/btn_acq_ihm": numero == 29,
        "entrees_ihm/commandes_generales/btn_on_ihm": numero == 14,
        "entrees_ihm/commandes_generales/btn_off_ihm": numero == 27,
        "entrees_ihm/produit/diametre_produit": 1.8 if nouveau_produit else 2.5,
        "entrees_ihm/produit/type_produit": "PLASTIQUE" if nouveau_produit else "METAL",
        "entrees_ihm/mode_auto/btn_stop_auto": numero == 25,
        "entrees_ihm/mode_auto/vitesse_auto_mot_": cadence_auto,
        "entrees_ihm/mode_auto/sens_mot_auto": False,
        "entrees_ihm/mode_auto/epaisseur1_cons": 0.65 if nouveau_produit else 0.85,
        "entrees_ihm/mode_manu/moteur_1/vitesse_manu_mot_1": cadence_manuelle,
        "entrees_ihm/mode_manu/moteur_1/sens_mot_1_manu": False,
        "entrees_ihm/mode_manu/moteur_2/vitesse_manu_mot_2": cadence_manuelle,
        "entrees_ihm/mode_manu/moteur_2/sens_mot_2_manu": True,
        "moteur_1/mesures/vitesse": vitesse_1,
        "moteur_1/mesures/couple": round(vitesse_1 * 0.0008 * rayon_1 / 120, 2),
        "moteur_1/consignes/vitesse": consigne,
        "moteur_2/mesures/vitesse": vitesse_2,
        "moteur_2/mesures/couple": round(vitesse_2 * 0.0014 * rayon_2 / 90, 2),
        "moteur_2/consignes/vitesse": consigne,
        "capteur_dist_1/mesures/rayon_bobine_1": round(rayon_1, 1),
        "capteur_dist_2/mesures/rayon_bobine_2": round(rayon_2, 1),
        "tensiometre/mesures/tension_fil": round(vitesse_2 * (0.024 if nouveau_produit else 0.031), 1),
    }
    return {PREFIXE + topic: valeur for topic, valeur in valeurs.items()}


def sql_texte(texte):
    # L'hexadécimal préserve exactement le JSON quel que soit le mode SQL.
    return "CONVERT(X'" + texte.encode("utf-8").hex() + "' USING utf8mb4)"


def insertion(valeurs):
    lignes = [
        f"SELECT {sql_texte(topic)} AS topic, {sql_texte(json.dumps(valeur))} AS valeur"
        for topic, valeur in valeurs.items()
    ]
    return (
        "SET time_zone = '+00:00';\n"
        "INSERT INTO Historique (Id_variable, `timestamp`, valeur)\n"
        "SELECT v.Id, CURRENT_TIMESTAMP(3), lot.valeur\n"
        "FROM Variables AS v JOIN (\n" + "\nUNION ALL\n".join(lignes)
        + "\n) AS lot ON BINARY v.topic_mqtt = lot.topic;\nSELECT ROW_COUNT();\n"
    )


def executer(args, sql):
    commande = [
        "docker", "exec", "-i", args.conteneur, "sh", "-ec",
        'export MYSQL_PWD="${MARIADB_ROOT_PASSWORD:?mot de passe MariaDB absent}"; '
        'exec mariadb --user=root --batch --skip-column-names --database="$1"',
        "simulation", args.base,
    ]
    resultat = subprocess.run(
        commande, input=sql, encoding="utf-8", capture_output=True, check=True, timeout=9,
    )
    return resultat.stdout.strip()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--conteneur", default="mariadb")
    parser.add_argument("--base", default="enrouleur_michelin")
    parser.add_argument("--etat-marche", default="MARCHE", help="chaîne écrite pendant la marche simulée")
    parser.add_argument("--apercu", action="store_true", help="affiche les lots sans connexion à MariaDB")
    args = parser.parse_args()

    lots = [lot(numero, args.etat_marche) for numero in range(NOMBRE_LOTS)]
    if args.apercu:
        for numero, valeurs in enumerate(lots):
            print(json.dumps({"seconde": numero * INTERVALLE, "valeurs": valeurs}, ensure_ascii=False))
        return

    topics = ", ".join(sql_texte(topic) for topic in lots[0])
    resultat = executer(args, f"SELECT topic_mqtt FROM Variables WHERE BINARY topic_mqtt IN ({topics});")
    trouves = resultat.splitlines()
    manquants = sorted(set(lots[0]) - set(trouves))
    if manquants or len(trouves) != len(lots[0]):
        raise SystemExit("Catalogue incomplet ou topics en double. Aucun lot écrit.\n" + "\n".join(manquants))

    debut = time.monotonic()
    for numero, valeurs in enumerate(lots):
        time.sleep(max(0, debut + numero * INTERVALLE - time.monotonic()))
        nb = int(executer(args, insertion(valeurs)))
        if nb != len(valeurs):
            raise SystemExit(f"Lot {numero + 1} : {nb} lignes écrites, {len(valeurs)} attendues.")
        etat = valeurs[PREFIXE + "etat_machine"]
        vitesse = valeurs[PREFIXE + "moteur_1/mesures/vitesse"]
        print(f"Lot {numero + 1:02}/{NOMBRE_LOTS} | {etat} | M1 : {vitesse} tr/min | {nb} lignes", flush=True)

    time.sleep(max(0, debut + NOMBRE_LOTS * INTERVALLE - time.monotonic()))
    print(f"Simulation terminée : {sum(map(len, lots))} lignes insérées.")


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        sys.exit("Simulation interrompue. Les lots déjà insérés sont conservés.")
    except subprocess.CalledProcessError as erreur:
        sys.exit(erreur.stderr.strip() or str(erreur))
    except (OSError, subprocess.TimeoutExpired) as erreur:
        sys.exit(str(erreur))
