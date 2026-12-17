# pip install mysql-connector-python colorama

import mysql.connector
from mysql.connector import Error
from colorama import Fore, init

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

TARGET_ROLE = "visiteurs"
TARGET_HOST = "localhost"


# =============================================================================
# CONNEXION
# =============================================================================


def get_connection():
    """Établit et retourne une connexion vers la base MySQL."""
    return mysql.connector.connect(**DB_CONFIG)


# =============================================================================
# VERIFICATION DU ROLE
# =============================================================================


def verifier_role_existe(cursor, role_name: str) -> bool:
    """Vérifie que le rôle cible existe sur le serveur MySQL via SHOW GRANTS."""
    try:
        cursor.execute(f"SHOW GRANTS FOR {role_name}")
        cursor.fetchall()
        return True
    except Error:
        return False


# =============================================================================
# UTILISATEURS MYSQL
# =============================================================================


def recuperer_visiteurs(cursor) -> list[dict]:
    """Récupère les identifiants visiteurs et leur mot de passe initial (AAAAMMJJ)."""
    info("Récupération des visiteurs...")
    cursor.execute("SELECT id, DATE_FORMAT(dateEmbauche, '%Y%m%d') AS mdp FROM visiteur")
    visiteurs = cursor.fetchall()

    if not visiteurs:
        warning("Aucun visiteur trouvé.")
    else:
        success(f"{len(visiteurs)} visiteur(s) trouvé(s).")

    return visiteurs


def creer_comptes_visiteurs(cursor, visiteurs: list[dict], role_name: str, host: str) -> int:
    """Crée ou recrée les comptes MySQL des visiteurs et leur rattache le rôle existant."""
    info("Création des utilisateurs MySQL...")
    crees = 0

    for row in visiteurs:
        id_visiteur = row["id"]
        mdp = row["mdp"]

        try:
            cursor.execute(f"DROP USER IF EXISTS '{id_visiteur}'@'{host}'")
            cursor.execute(
                f"CREATE USER '{id_visiteur}'@'{host}' IDENTIFIED BY '{mdp}' DEFAULT ROLE {role_name}"
            )
            cursor.execute(f"GRANT {role_name} TO '{id_visiteur}'@'{host}'")
            success(f"Utilisateur '{id_visiteur}' créé et rattaché au rôle '{role_name}'.")
            crees += 1
        except Error as e:
            error(f"Erreur pour '{id_visiteur}' : {e}")

    return crees


# =============================================================================
# PROGRAMME PRINCIPAL
# =============================================================================


def main() -> None:
    db = None
    cursor = None

    print()
    info("Création des comptes utilisateurs MySQL visiteurs...")

    try:
        db = get_connection()
        cursor = db.cursor(dictionary=True)

        if not verifier_role_existe(cursor, TARGET_ROLE):
            error(f"Le rôle '{TARGET_ROLE}' n'existe pas. Créez-le avant d'exécuter ce script.")
            return

        print()
        visiteurs = recuperer_visiteurs(cursor)
        if not visiteurs:
            return

        print()
        nb_crees = creer_comptes_visiteurs(cursor, visiteurs, TARGET_ROLE, TARGET_HOST)
        info(f"Comptes créés : {nb_crees}/{len(visiteurs)}")

        db.commit()
        print()
        success("Création des comptes terminée avec succès.")

    except Error as e:
        if db and db.is_connected():
            db.rollback()
        print()
        error(f"Erreur MySQL : {e}")

    except Exception as e:
        if db and db.is_connected():
            db.rollback()
        print()
        error(f"Erreur inattendue : {e}")

    finally:
        if cursor is not None:
            cursor.close()
        if db is not None and db.is_connected():
            db.close()


# =============================================================================
# RUN
# =============================================================================

if __name__ == "__main__":
    try:
        main()
    finally:
        input("\nAppuyez sur Entrée pour fermer la fenêtre d'exécution...")