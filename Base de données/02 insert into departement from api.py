from colorama import Fore, init
import mysql.connector
import requests

# =============================================================================
# INIT
# =============================================================================

init(autoreset=True)


# =============================================================================
# AFFICHAGE
# =============================================================================


def error(msg: str) -> None:
    print(Fore.RED + msg)


def success(msg: str) -> None:
    print(Fore.GREEN + msg)


def warning(msg: str) -> None:
    print(Fore.YELLOW + msg)


def info(msg: str) -> None:
    print(Fore.CYAN + "➜ " + msg)


# =============================================================================
# CONFIGURATION
# =============================================================================

DB_CONFIG = {
    "host": "localhost",
    "port": 3306,
    "database": "gsb",
    "user": "root",
    "password": "",
    "charset": "utf8mb4",
    "collation": "utf8mb4_unicode_ci",
}

URL = "https://geo.api.gouv.fr/departements"


# =============================================================================
# CONNEXION
# =============================================================================


def ouvrir_connexion(config: dict):
    try:
        conn = mysql.connector.connect(**config)
        cible = f" à la base '{config['database']}'" if config.get("database") else ""
        success(f"Connecté{cible} ({conn.server_info})")
        return conn
    except mysql.connector.Error as err:
        error(f"Impossible de se connecter au serveur SQL : {err.msg}")
        return None


def fermer_connexion(conn, cursor=None) -> None:
    if cursor is not None:
        try:
            cursor.close()
        except Exception:
            pass
    if conn is not None:
        try:
            if conn.is_connected():
                conn.close()
                info("Connexion fermée")
        except Exception:
            pass


# =============================================================================
# IMPORT API
# =============================================================================


def fetch_json_from_url(url: str):
    response = requests.get(url, timeout=15)
    response.raise_for_status()
    return response.json()


# =============================================================================
# MAIN
# =============================================================================


def main() -> None:
    print()
    info("Démarrage de l'importation des départements...")

    conn = ouvrir_connexion(DB_CONFIG)
    if conn is None:
        return

    cursor = None
    nb_importes = 0

    try:
        departements = fetch_json_from_url(URL)
        cursor = conn.cursor()

        conn.start_transaction()

        cmd = """
            INSERT INTO departement (code, nom)
            VALUES (%s, %s)
            ON DUPLICATE KEY UPDATE
                nom = VALUES(nom)
        """

        for dep in departements:
            # Exclure les DOM (code sur 3 caractères)
            if len(dep["code"]) == 3:
                continue

            cursor.execute(cmd, (dep["code"], dep["nom"]))
            nb_importes += 1

        conn.commit()
        success(f"Importation des départements terminée ({nb_importes} départements traités).")
        success("Transaction validée.")

    except Exception as e:
        if conn is not None:
            try:
                conn.rollback()
            except Exception:
                pass
        error(f"Erreur lors de l'importation : {e}")

    finally:
        fermer_connexion(conn, cursor)


if __name__ == "__main__":
    try:
        main()
    finally:
        input("\nAppuyez sur Entrée pour fermer la fenêtre d'exécution...")