# pip install mysql-connector-python colorama

import mysql.connector
from mysql.connector import errorcode
from colorama import init, Fore, Style

# === Initialisation Colorama ===
init(autoreset=True)

# ================= AFFICHAGE =====================
def error(msg):
    print(Fore.RED + Style.BRIGHT + "✖ " + msg)

def success(msg):
    print(Fore.GREEN + Style.BRIGHT + "✔ " + msg)

def warning(msg):
    print(Fore.YELLOW + Style.BRIGHT + "⚠ " + msg)

def info(msg):
    print(Fore.CYAN + Style.BRIGHT + "➜ " + msg)

# ================= CONFIGURATION =================
DB_CONFIG = {
    "host": "localhost",
    "database": "gsb",
    "user": "root",
    "password": "",
    "port": 3306
}

# ==================== Connexion ====================
def connect_mysql():
    try:
        cnx = mysql.connector.connect(
            host=DB_CONFIG["host"],
            user=DB_CONFIG["user"],
            password=DB_CONFIG["password"],
            port=DB_CONFIG["port"]
        )
        return cnx
    except mysql.connector.Error as err:
        if err.errno == errorcode.ER_ACCESS_DENIED_ERROR:
            error("Accès refusé : identifiants incorrects.")
        else:
            error(f"Erreur MySQL : {err}")
        return None

# ==================== Liste des utilisateurs ====================
def list_users(cursor):
    database = DB_CONFIG["database"]

    # Droits directs
    query = """
        SELECT user, host
        FROM mysql.db
        WHERE Db=%s
        GROUP BY user, host
        ORDER BY user;
    """
    cursor.execute(query, (database,))
    direct_users = cursor.fetchall()

    # Utilisateurs avec rôle 'visiteurs'
    cursor.execute("""
        SELECT u.user, u.host
        FROM mysql.user u
        JOIN mysql.role_edges re ON re.to_user = u.user AND re.to_host = u.host
        JOIN mysql.user r ON r.user = re.from_user AND r.host = re.from_host
        WHERE r.user='visiteurs'
        ORDER BY u.user;
    """)
    role_users = cursor.fetchall()

    if not direct_users and not role_users:
        warning(f"Aucun utilisateur trouvé pour la base '{database}'.")
        return

    if direct_users:
        info(f"Utilisateurs avec droits directs sur '{database}':")
        for user, host in direct_users:
            print(f" - {user}@{host}")

    if role_users:
        info("Utilisateurs avec rôle 'visiteurs' :")
        for user, host in role_users:
            print(f" - {user}@{host}")

# ==================== MAIN ====================
def main():
    info(f"Liste des utilisateurs pour la base '{DB_CONFIG['database']}'")

    cnx = connect_mysql()

    if cnx is None:
        error("Connexion à MySQL impossible.")
        input("\nAppuyez sur Entrée pour fermer le programme")
        return

    cursor = cnx.cursor()

    try:
        list_users(cursor)
    except mysql.connector.Error as err:
        error(f"Erreur MySQL : {err}")
    finally:
        if cursor:
            cursor.close()
        if cnx.is_connected():
            cnx.close()

    input("\nAppuyez sur Entrée pour fermer le programme")

# ==================== EXECUTION ====================
if __name__ == "__main__":
    main()