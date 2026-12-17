import os
from pathlib import Path
from colorama import Fore, init
import mysql.connector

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

SCRIPT_PATH = Path(__file__).resolve()
SCRIPT_DIR = SCRIPT_PATH.parent
NOM_SCRIPT_SQL = SCRIPT_PATH.stem + ".sql"

TARGET_ROLE = "visiteurs"
TARGET_HOST = "localhost"

DB_CONFIG = {
    "host": "localhost",
    "port": 3306,
    "user": "root",
    "password": "",
    "charset": "utf8mb4",
    "collation": "utf8mb4_unicode_ci",
}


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
# EXECUTION SQL
# =============================================================================


def verifier_script_sql(repertoire: Path, nom_sql: str) -> Path | None:
    """Vérifie l'existence du fichier .sql portant le même nom que le script Python."""
    chemin_sql = repertoire / nom_sql
    if not chemin_sql.is_file():
        error(f"Fichier SQL introuvable : {chemin_sql}")
        return None
    return chemin_sql


def executer_script_sql(conn, chemin_sql: Path) -> bool:
    """Exécute un fichier .sql complet (y compris triggers et DELIMITER) via mysql-connector."""
    nom_fichier = os.path.basename(chemin_sql)
    print()
    info(f"Exécution de '{nom_fichier}'...")

    cursor = None
    try:
        with open(chemin_sql, "r", encoding="utf-8-sig") as fichier:
            contenu_sql = fichier.read()

        for ligne in contenu_sql.splitlines():
            ligne_epuree = ligne.strip()
            if ligne_epuree.startswith("-- "):
                texte = ligne_epuree[3:].strip()
                if texte and set(texte) != {"-"}:
                    info(texte)

        cursor = conn.cursor()
        cursor.execute(contenu_sql, map_results=True)
        for _, result_set in cursor.fetchsets():
            if result_set:
                for ligne in result_set:
                    print("  ", ligne)

        conn.commit()
        success(f"Script '{nom_fichier}' exécuté avec succès.")
        return True

    except mysql.connector.Error as err:
        conn.rollback()
        error(f"Erreur SQL dans '{nom_fichier}' (code {err.errno}) : {err.msg}")
        return False
    except Exception as exc:
        conn.rollback()
        error(f"Erreur inattendue avec '{nom_fichier}' : {exc}")
        return False
    finally:
        if cursor is not None:
            try:
                cursor.close()
            except Exception:
                pass





# =============================================================================
# MAIN
# =============================================================================


def main() -> None:
    print()
    info(f"Démarrage du lancement du script SQL '{NOM_SCRIPT_SQL}'")

    chemin_complet = verifier_script_sql(SCRIPT_DIR, NOM_SCRIPT_SQL)
    if chemin_complet is None:
        return

    conn = ouvrir_connexion(DB_CONFIG)
    if conn is None:
        return

    try:
        executer_script_sql(conn, chemin_complet)
    finally:
        fermer_connexion(conn)


if __name__ == "__main__":
    try:
        main()
    finally:
        input("\nAppuyez sur Entrée pour fermer la fenêtre d'exécution...")