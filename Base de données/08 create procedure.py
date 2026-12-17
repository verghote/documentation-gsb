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

BASE_DIR = Path(__file__).resolve().parent
DATA_DIR = BASE_DIR / "procedure"

DB_CONFIG = {
    "host": "localhost",
    "port": 3306,
    "database": "gsb",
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


def afficher_commentaires_sql(contenu_sql: str) -> None:
    """Affiche uniquement les commentaires commençant par '-- ' (ignore les '#' et les séparateurs)."""
    for ligne in contenu_sql.splitlines():
        ligne_epuree = ligne.strip()
        if ligne_epuree.startswith("-- "):
            texte = ligne_epuree[3:].strip()
            if texte and set(texte) != {"-"}:
                info(texte)


def executer_script_sql(conn, chemin_sql: Path) -> bool:
    """Exécute un fichier .sql complet (y compris triggers et DELIMITER) via mysql-connector."""
    nom_fichier = chemin_sql.name
    print()
    info(f"Exécution de '{nom_fichier}'...")

    cursor = None
    try:
        with open(chemin_sql, "r", encoding="utf-8-sig") as fichier:
            contenu_sql = fichier.read()

        afficher_commentaires_sql(contenu_sql)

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
    info("Démarrage de l'import des triggers")

    if not DATA_DIR.exists():
        error(f"Le dossier '{DATA_DIR.name}' est introuvable.")
        return

    script_files = sorted(DATA_DIR.glob("*.sql"), key=lambda p: p.name.lower())
    if not script_files:
        warning(f"Aucun fichier sql trouvé dans '{DATA_DIR.name}'.")
        return

    conn = ouvrir_connexion(DB_CONFIG)
    if conn is None:
        return

    nb_ok = 0
    nb_erreurs = 0

    try:
        for file in script_files:
            if executer_script_sql(conn, file):
                nb_ok += 1
            else:
                nb_erreurs += 1

        print()
        if nb_erreurs == 0:
            success(f"Import terminé : {nb_ok}/{len(script_files)} fichier(s) importé(s).")
        else:
            warning(f"Import terminé avec erreurs : {nb_ok} réussi(s), {nb_erreurs} en erreur.")

    finally:
        fermer_connexion(conn)


if __name__ == "__main__":
    try:
        main()
    finally:
        input("\nAppuyez sur Entrée pour fermer la fenêtre d'exécution...")