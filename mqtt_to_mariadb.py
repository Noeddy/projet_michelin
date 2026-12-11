import json
import pymysql
import paho.mqtt.client as mqtt

MQTT_HOST = "127.0.0.1"
MQTT_PORT = 1883
MQTT_USER = "admin"
MQTT_PASS = "isip-2026"
MQTT_TOPIC = "insa/lyon/ge_isip/banc_01/#"

DB_HOST = "127.0.0.1"
DB_USER = "ISIP"
DB_PASS = "ISIP2026"
DB_NAME = "enrouleur_michelin"

db = pymysql.connect(
    host=DB_HOST,
    user=DB_USER,
    password=DB_PASS,
    database=DB_NAME,
    autocommit=True,
)
cursor = db.cursor()


def charger_variables():
    cursor.execute("SELECT topic_mqtt, Id, type_donnee FROM Variables")
    mapping = {}
    for topic_mqtt, var_id, type_donnee in cursor.fetchall():
        mapping[topic_mqtt] = (var_id, (type_donnee or "").upper())
    return mapping


variables_par_topic = charger_variables()


def parser_valeur_json(raw_str: str, type_donnee: str) -> str:
    val_clean = raw_str.strip()

    # Si le payload est déjà un JSON valide, on le conserve tel quel
    try:
        parsed = json.loads(val_clean)
        if type_donnee == "FLOAT":
            return json.dumps(float(parsed))
        if type_donnee == "BOOL":
            if isinstance(parsed, bool):
                return json.dumps(parsed)
            if isinstance(parsed, (int, float)):
                return json.dumps(bool(parsed))
        if type_donnee == "STRING":
            return json.dumps(str(parsed))
        return json.dumps(parsed)
    except (json.JSONDecodeError, ValueError, TypeError):
        pass

    # Conversion depuis texte brut (ex. "21.5", "true", "1", "RUN")
    if type_donnee == "FLOAT":
        return json.dumps(float(val_clean.replace(",", ".")))
    if type_donnee == "BOOL":
        low = val_clean.lower()
        if low in ("1", "true", "on", "vrai", "yes"):
            return json.dumps(True)
        if low in ("0", "false", "off", "faux", "no"):
            return json.dumps(False)
        raise ValueError(f"Booléen invalide : '{raw_str}'")

    return json.dumps(raw_str)


def on_connect(client, userdata, flags, reason_code, properties=None):
    if reason_code == 0 or str(reason_code) == "Success":
        client.subscribe(MQTT_TOPIC, qos=1)
        print(f"Connecté au broker, abonné à '{MQTT_TOPIC}' ({len(variables_par_topic)} variables chargées)")
    else:
        print(f"Échec de connexion MQTT : {reason_code}")


def on_message(client, userdata, msg):
    global variables_par_topic

    info = variables_par_topic.get(msg.topic)
    if info is None:
        # Recharge au cas où une variable aurait été ajoutée en base après le démarrage
        variables_par_topic = charger_variables()
        info = variables_par_topic.get(msg.topic)

    if info is None:
        print(f"Topic ignoré (absent de Variables) : {msg.topic}")
        return

    var_id, type_donnee = info
    payload_str = msg.payload.decode("utf-8", errors="replace")

    try:
        valeur_json = parser_valeur_json(payload_str, type_donnee)
        cursor.execute(
            "INSERT INTO Historique (Id_variable, valeur) VALUES (%s, %s)",
            (var_id, valeur_json),
        )
        print(f"[{msg.topic}] (id={var_id}, {type_donnee}) -> {valeur_json}")
    except Exception as e:
        print(f"Erreur traitement message sur '{msg.topic}' ({payload_str!r}) : {e}")


client = mqtt.Client(mqtt.CallbackAPIVersion.VERSION2)
client.username_pw_set(MQTT_USER, MQTT_PASS)
client.on_connect = on_connect
client.on_message = on_message

client.connect(MQTT_HOST, MQTT_PORT, keepalive=60)
client.loop_forever()