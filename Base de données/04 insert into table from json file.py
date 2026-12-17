import json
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
DATA_DIR = BASE_DIR / "data"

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
# IMPORT JSON
# =============================================================================


def load_json(path: Path):
    with open(path, "r", encoding="utf-8-sig") as f:
        return json.load(f)


def format_sql_value(val) -> str:
    """Convertit une valeur Python en littéral SQL simple."""
    if val is None:
        return "NULL"
    if isinstance(val, bool):
        return "1" if val else "0"
    if isinstance(val, (int, float)):
        return str(val)
    texte = str(val).replace("'", "''")
    return f"'{texte}'"


def import_table(cursor, table_name: str, records: list[dict]) -> None:
    if not records:
        raise ValueError("fichier JSON vide")

    info(f"Import de '{table_name}'")

    columns = list(records[0].keys())
    col_names = ", ".join(columns)

    values = ""
    for row in records:
        values += "("
        for col in columns:
            valeur_sql = format_sql_value(row[col])
            values += valeur_sql + ", "
        values = values[:-2] + "),\n"

    values = values[:-2]
    sql = f"INSERT INTO {table_name} ({col_names}) VALUES\n{values};"

    cursor.execute(f"TRUNCATE TABLE {table_name}")
    cursor.execute(sql)

    success(f"{len(records)} lignes importées")


# =============================================================================
# MAIN
# =============================================================================


def main() -> None:
    print()
    info("Démarrage de l'import des fichiers JSON")

    if not DATA_DIR.exists():
        error("Le dossier data est introuvable.")
        return

    json_files = sorted(DATA_DIR.glob("*.json"))
    if not json_files:
        error("Aucun fichier JSON trouvé.")
        return

    conn = ouvrir_connexion(DB_CONFIG)
    if conn is None:
        return

    cursor = None
    nb_ok = 0
    nb_erreurs = 0

    try:
        cursor = conn.cursor()

        info("Désactivation des clés étrangères")
        cursor.execute("SET FOREIGN_KEY_CHECKS = 0")

        for file in json_files:
            table_name = file.stem
            try:
                records = load_json(file)
                import_table(cursor, table_name, records)
                conn.commit()
                nb_ok += 1
            except Exception as e:
                conn.rollback()
                nb_erreurs += 1
                error(
                    f"Erreur sur '{file.name}' (table '{table_name}') : {e} → passage au fichier suivant."
                )

        print()
        if nb_erreurs == 0:
            success(f"Import terminé : {nb_ok}/{len(json_files)} fichier(s) importé(s).")
        else:
            warning(f"Import terminé avec erreurs : {nb_ok} réussi(s), {nb_erreurs} en erreur.")

    except Exception as e:
        conn.rollback()
        error(f"Erreur critique d'exécution : {e}")

    finally:
        if cursor is not None:
            try:
                cursor.execute("SET FOREIGN_KEY_CHECKS = 1")
                info("Réactivation des clés étrangères")
            except Exception:
                pass
        fermer_connexion(conn, cursor)


if __name__ == "__main__":
    try:
        main()
    finally:
        input("\nAppuyez sur Entrée pour fermer la fenêtre d'exécution...")