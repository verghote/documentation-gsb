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
# SUPPRESSION DES COMPTES ET DU RÔLE
# =============================================================================


def supprimer_comptes_visiteurs(cursor, visiteurs: list[dict]) -> int:
    """Supprime les comptes MySQL associés aux visiteurs et retourne le nombre traité."""
    supprimes = 0

    for row in visiteurs:
        id_visiteur = str(row["id"]).strip()
        if not id_visiteur:
            warning("Identifiant visiteur vide ignoré.")
            continue

        try:
            cursor.execute(f"DROP USER IF EXISTS '{id_visiteur}'@'{TARGET_HOST}'")
            success(f"Utilisateur '{id_visiteur}'@'{TARGET_HOST}' supprimé.")
            supprimes += 1
        except Error as e:
            error(f"Erreur lors de la suppression de '{id_visiteur}' : {e}")

    return supprimes


def supprimer_role_visiteurs(cursor, role_name: str) -> bool:
    """Supprime le rôle MySQL dédié aux visiteurs."""
    try:
        cursor.execute(f"DROP ROLE IF EXISTS '{role_name}'")
        success(f"Rôle '{role_name}' supprimé.")
        return True
    except Error as e:
        error(f"Erreur lors de la suppression du rôle '{role_name}' : {e}")
        return False


# =============================================================================
# PROGRAMME PRINCIPAL
# =============================================================================


def main() -> None:
    db = None
    cursor = None

    print()
    info(f"=== Nettoyage des comptes et du rôle '{TARGET_ROLE}' ===")

    try:
        info("Connexion à la base de données...")
        db = get_connection()
        cursor = db.cursor(dictionary=True)
        success("Connexion établie.")
        print()

        info("Récupération des visiteurs...")
        cursor.execute("SELECT id FROM visiteur")
        visiteurs = cursor.fetchall()

        if not visiteurs:
            warning("Aucun visiteur trouvé dans la table 'visiteur'.")
        else:
            success(f"{len(visiteurs)} visiteur(s) trouvé(s).")

        print()
        info("Suppression des utilisateurs MySQL...")
        nb_supprimes = supprimer_comptes_visiteurs(cursor, visiteurs)
        info(f"Comptes traités : {nb_supprimes}/{len(visiteurs)}")

        print()
        info(f"Suppression du rôle '{TARGET_ROLE}'...")
        supprimer_role_visiteurs(cursor, TARGET_ROLE)

        db.commit()
        print()
        success("Opération de suppression terminée.")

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