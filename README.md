# Supervision du banc d’enroulage et de déroulage Michelin

Projet ISIP · Génie électrique · INSA Lyon

Le projet vise à suivre le fonctionnement du banc 01 depuis Grafana. L’opérateur doit pouvoir comparer la vitesse mesurée de chaque moteur à sa consigne et retrouver, sur la même période, les états des entrées physiques et les commandes de l’IHM.

## Architecture et avancement

| Composant | Rôle et état actuel |
|---|---|
| ESP32 | Le prototype Arduino/FreeRTOS, fourni séparément du dépôt, tente de publier `{}` chaque seconde sur `insa/lyon/ge_isip/banc_01/mesures`. L’adresse du broker et la liaison Ethernet restent à configurer sur le banc. |
| Acquisition MQTT | L’architecture prévoit un broker et un collecteur sur le Raspberry Pi. Ces deux services restent à intégrer pour alimenter MariaDB à partir des publications. |
| MariaDB | [compose.yaml](compose.yaml) démarre la base. Le script complémentaire `backup.sql` initialise le catalogue du banc et la table d’historique. |
| Grafana | [grafana/mariadb.yaml](grafana/mariadb.yaml) configure la source MySQL **Michelin MariaDB**. L’export de démonstration « Vue générale » utilise Grafana TestData. Ses panneaux peuvent donc afficher des valeurs avant le raccordement du banc. |

## Démarrer MariaDB et Grafana

Prérequis : un hôte équipé de Docker et du plugin Docker Compose, avec les ports 3306 et 3000 disponibles. Exécuter les commandes depuis le répertoire contenant `compose.yaml`. Vérifier que `grafana/mariadb.yaml` est présent avant le démarrage.

1. Pour une première installation, créer un fichier `.env` local à côté de `compose.yaml`. Remplacer les trois valeurs d’exemple par des mots de passe distincts. Sur une installation existante, conserver les identifiants associés aux données.

   ```dotenv
   DB_NAME=enrouleur_michelin
   DB_USER=grafana_reader
   DB_PASSWORD=remplacer_par_le_mot_de_passe_du_lecteur
   GRAFANA_DB_PASSWORD=remplacer_par_le_mot_de_passe_du_lecteur
   DB_ROOT_PASSWORD=remplacer_par_le_mot_de_passe_root
   GRAFANA_ADMIN_PASSWORD=remplacer_par_le_mot_de_passe_admin_grafana
   ```

   Cet exemple utilise le compte créé par MariaDB à la première initialisation. Les deux variables de mot de passe du lecteur doivent correspondre. L’utilisateur créé par l’image MariaDB dispose initialement de droits étendus sur la base. Pour l’exploitation, limiter `grafana_reader` au droit `SELECT` et réserver l’écriture au collecteur.

2. Vérifier la configuration et lancer les services.

   ```sh
   docker compose config --quiet
   docker compose up -d
   docker compose ps
   ```

3. Attendre que MariaDB indique `healthy`. Sur l’hôte Docker, ouvrir [Grafana](http://127.0.0.1:3000) avec le compte `admin` et le mot de passe défini plus haut lors de la première installation. Pour consulter Grafana depuis un PC lorsque Docker tourne sur le Raspberry Pi, ouvrir un tunnel en remplaçant le compte et le nom d’hôte ci-dessous, puis utiliser la même URL sur le PC.

   ```sh
   ssh -L 3000:127.0.0.1:3000 utilisateur@raspberrypi
   ```

## Initialiser et vérifier le catalogue du banc

Le script complémentaire `backup.sql` cible la base `enrouleur_michelin`. Sur une installation neuve, placer le script dans le répertoire courant et l’importer **une seule fois, sur des tables vides**. Les insertions du catalogue utilisent des identifiants prédéfinis.

```sh
docker compose cp backup.sql mariadb:/tmp/banc-init.sql
docker compose exec mariadb mariadb -u root -p
```

Dans le client MariaDB, saisir le mot de passe root à l’invite, puis exécuter les commandes suivantes. Si la base est déjà initialisée, passer directement aux requêtes de vérification après `USE`.

```sql
SOURCE /tmp/banc-init.sql
USE enrouleur_michelin;
SELECT COUNT(*) AS nb_noeuds FROM Noeuds;
SELECT COUNT(*) AS nb_variables FROM Variables;
```

Le catalogue initial contient **21 nœuds et 33 variables**. La table `Noeuds` décrit la hiérarchie du banc. La table `Variables` associe chaque signal à un topic MQTT, un type et une unité éventuelle. La table `Historique` associe chaque valeur JSON à sa variable et à un horodatage de précision milliseconde.

Par exemple, la vitesse mesurée du moteur 1 correspond au topic `insa/lyon/ge_isip/banc_01/moteur_1/mesures/vitesse`. Le prototype ESP32 publie actuellement sur un topic commun. Le raccordement nécessite donc soit une publication par variable, soit un collecteur qui associe chaque champ du message à la bonne variable.

## Vérifier la supervision

Dans Grafana, ouvrir la source **Michelin MariaDB** et lancer **Save & test**. Pour vérifier ensuite l’arrivée des mesures, exécuter cette requête dans MariaDB ou dans l’éditeur SQL de Grafana, au format tableau.

```sql
SELECT h.timestamp, v.topic_mqtt, h.valeur, v.unite
FROM Historique AS h
JOIN Variables AS v ON v.Id = h.Id_variable
ORDER BY h.timestamp DESC, h.Id DESC
LIMIT 10;
```

Un résultat vide est attendu juste après l’initialisation. Pour afficher les mesures réelles dans la vue générale, remplacer les requêtes TestData des panneaux par des requêtes sur **Michelin MariaDB**.

## Simuler des données dans Grafana

Le script [`grafana/simuler_banc_01.py`](grafana/simuler_banc_01.py) alimente MariaDB avec des données fictives du banc 01 pendant **5 minutes**. Il insère un lot de **33 valeurs toutes les 10 secondes** pour tester les tableaux de bord Grafana. Le scénario alterne démarrage manuel, montée en vitesse, arrêt, changement de produit et redémarrage en mode automatique.

Depuis la racine du dépôt, avec le conteneur MariaDB démarré :

```bash
python3 grafana/simuler_banc_01.py
```

Dans Grafana, sélectionnez **Last 5 minutes** et un rafraîchissement de **5 s** pour suivre les mesures. Pour afficher les valeurs simulées sans écrire dans MariaDB, lancez le script avec `--apercu`.

## Arrêt et persistance

`docker compose stop` arrête les services et `docker compose start` les relance. Les fichiers MariaDB se trouvent dans `mariadb/data/`. Grafana conserve ses tableaux de bord et ses réglages dans le volume Docker `grafana_data`. Pour diagnostiquer un démarrage, utiliser `docker compose logs --tail=50 mariadb grafana`.




## Installation de l'environnement Python

Le script `mqtt_to_mariadb.py` assure la récupération des données publiées sur le broker MQTT et leur insertion dans la base de données MariaDB. Son exécution nécessite un environnement virtuel Python et l'installation des dépendances du projet.

Depuis la racine du dépôt, créer et activer l'environnement virtuel :

```bash
python3 -m venv .venv
source .venv/bin/activate
```

Mettre à jour `pip` et installer les dépendances référencées dans le fichier [`pythLibs.txt`](pythLibs.txt) :

```bash
python -m pip install --upgrade pip
pip install -r pythLibs.txt
```

Si la création de l'environnement virtuel échoue sous Ubuntu, installer le paquet `python3-venv`.

## Lancer le collecteur MQTT

Avant de lancer le collecteur, vérifier que les conteneurs Mosquitto et MariaDB sont démarrés et que les paramètres de connexion renseignés dans le script [`mqtt_to_mariadb.py`](mqtt_to_mariadb.py) correspondent à la configuration de l'installation.

Le script étant exécuté directement sur la machine hôte et non dans un conteneur, les paramètres `MQTT_HOST` et `DB_HOST` doivent pointer vers `127.0.0.1`, sous réserve que les ports correspondants soient exposés sur l'hôte.

Activer l'environnement virtuel et lancer le script :

```bash
source .venv/bin/activate
python mqtt_to_mariadb.py
```

**Le collecteur doit rester en cours d'exécution pour assurer l'acquisition et l'historisation des données.** Le démarrage des conteneurs Docker ne suffit pas à lancer le collecteur.

## Configurer le démarrage automatique du collecteur

Afin de rendre l'acquisition des données autonome, le collecteur MQTT peut être exécuté automatiquement au démarrage de la machine hôte à l'aide d'un service `systemd`.

Le service démarre après Docker et redémarre automatiquement le script en cas d'arrêt de celui-ci.

### 1. Créer le service systemd

Créer le fichier suivant :

```bash
sudo nano /etc/systemd/system/mqtt-to-mariadb.service
```

Insérer la configuration ci-dessous :

```ini
[Unit]
Description=MQTT to MariaDB ingestion service (Projet Michelin)
After=network-online.target docker.service
Wants=network-online.target
Requires=docker.service

[Service]
Type=simple
User=leoba
WorkingDirectory=/home/leoba/projetMichelin/projet_michelin
ExecStart=/home/leoba/projetMichelin/projet_michelin/.venv/bin/python -u /home/leoba/projetMichelin/projet_michelin/mqtt_to_mariadb.py
Restart=always
RestartSec=5
Environment=PYTHONUNBUFFERED=1

[Install]
WantedBy=multi-user.target
```

**Attention :** adapter le nom de l'utilisateur et les chemins d'accès à l'emplacement réel du projet sur la machine hôte.

Vérifier également que les conteneurs Docker sont configurés pour redémarrer automatiquement. Le démarrage de Docker ne garantit pas que Mosquitto et MariaDB soient immédiatement disponibles.

### 2. Activer le service

Recharger la configuration de `systemd`, activer le démarrage automatique et lancer immédiatement le service :

```bash
sudo systemctl daemon-reload
sudo systemctl enable --now mqtt-to-mariadb.service
```

Vérifier que le service est activé et en cours d'exécution :

```bash
systemctl is-enabled mqtt-to-mariadb.service
systemctl is-active mqtt-to-mariadb.service
```

Les résultats attendus sont respectivement `enabled` et `active`.

### 3. Vérifier le fonctionnement du service

Consulter l'état du service :

```bash
sudo systemctl status mqtt-to-mariadb.service
```

Afficher les dernières lignes du journal :

```bash
sudo journalctl -u mqtt-to-mariadb.service -n 20 --no-pager
```

Pour suivre les journaux en temps réel :

```bash
sudo journalctl -u mqtt-to-mariadb.service -f
```

Vérifier que le collecteur se connecte correctement au broker MQTT et à MariaDB, sans erreur ni redémarrage successif.

## Tester la chaîne d'acquisition MQTT

Afin de vérifier le fonctionnement de la chaîne d'acquisition indépendamment de l'ESP32, publier une valeur fictive sur un topic MQTT référencé dans la table `Variables`.

```bash
docker exec mosquitto mosquitto_pub \
    -h localhost \
    -p 1883 \
    -u admin \
    -P "MOT_DE_PASSE_MQTT" \
    -t "insa/lyon/ge_isip/banc_01/tensiometre/mesures/tension_fil" \
    -m "21.5"
```

Vérifier ensuite l'insertion de la mesure dans MariaDB :

```bash
docker exec -it mariadb mariadb -u ISIP -p enrouleur_michelin
```

```sql
SELECT Id, Id_variable, valeur, timestamp
FROM Historique
ORDER BY Id DESC
LIMIT 3;
```

La valeur `21.5` doit apparaître dans la table `Historique`, associée à la variable correspondante et à son horodatage.

Cette manipulation permet de vérifier la chaîne d'acquisition suivante :

```mermaid
flowchart LR
    A[Publication MQTT] --> B[Mosquitto]
    B --> C[Collecteur Python]
    C --> D[(MariaDB)]
    D --> E[Grafana]
```

La visualisation dans Grafana nécessite un panneau configuré pour interroger la variable correspondante dans MariaDB.

## Gestion du service d'acquisition

| Action | Commande |
|---|---|
| Démarrer le collecteur | `sudo systemctl start mqtt-to-mariadb.service` |
| Arrêter le collecteur | `sudo systemctl stop mqtt-to-mariadb.service` |
| Redémarrer le collecteur | `sudo systemctl restart mqtt-to-mariadb.service` |
| Consulter son état | `sudo systemctl status mqtt-to-mariadb.service` |
| Consulter les journaux | `sudo journalctl -u mqtt-to-mariadb.service -f` |
| Désactiver le démarrage automatique et arrêter le service | `sudo systemctl disable --now mqtt-to-mariadb.service` |

Après toute modification du script Python, redémarrer le service pour prendre en compte les changements.

Ne pas exécuter simultanément le collecteur manuellement et via `systemd`, afin d'éviter une éventuelle double insertion des mesures.

## Précautions de configuration

Les identifiants et mots de passe utilisés doivent correspondre à ceux définis lors de l'installation. Les mots de passe ne doivent pas être enregistrés dans le README ni versionnés dans le dépôt Git.

Les fichiers `.env` et le répertoire `.venv/` doivent être exclus du versionnement à l'aide du fichier `.gitignore`.