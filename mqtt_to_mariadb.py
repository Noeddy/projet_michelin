import json
import pymysql
import paho.mqtt.client as mqtt

MQTT_HOST = "localhost"
MQTT_PORT = 1883
MQTT_USER = "admin"
MQTT_PASS = "isip-2026"
MQTT_TOPIC = "#"#"insa/lyon/ge_isip/banc_01/TENSION_FIL"

DB_HOST = "localhost"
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


def on_connect(client, userdata, flags, reason_code, properties=None):
    if reason_code == 0 or str(reason_code) == "Success":
        client.subscribe(MQTT_TOPIC, qos=1)
        print(f"Connecté au broker, abonné à '{MQTT_TOPIC}'")
    else:
        print(f"Échec de connexion MQTT : {reason_code}")


def on_message(client, userdata, msg):
    payload_str = msg.payload.decode("utf-8", errors="replace")
    cursor.execute(
        "INSERT INTO telemetry (topic, payload) VALUES (%s, %s)",
        (msg.topic, payload_str),
    )
    print(f"[{msg.topic}] -> {payload_str}")


client = mqtt.Client(mqtt.CallbackAPIVersion.VERSION2)
client.username_pw_set(MQTT_USER, MQTT_PASS)
client.on_connect = on_connect
client.on_message = on_message

client.connect(MQTT_HOST, MQTT_PORT, keepalive=60)
client.loop_forever()