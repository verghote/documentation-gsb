import subprocess
from pathlib import Path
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

TARGET_DB = "gsb"

MYSQL = Path(r"C:\wamp64\bin\mysql\mysql9.7.4\bin\mysql.exe")

MYSQL_USER = "root"
MYSQL_PASSWORD = ""
MYSQL_HOST = "localhost"
MYSQL_PORT = "3306"

BACKUP_DIR = Path(__file__).resolve().parent / "backup"
BACKUP_FILE = BACKUP_DIR / f"{TARGET_DB}.sql"


# =============================================================================
# OUTILS
# =============================================================================


def run(cmd: list[str], stdin_data=None) -> subprocess.CompletedProcess:
    """Exécute une commande système et retourne stdout/stderr en binaire."""
    return subprocess.run(
        cmd,
        input=stdin_data,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
    )


def confirmer_restauration(dbname: str, dump_file: Path, db_exists: bool) -> bool:
    """Demande une confirmation explicite avant de restaurer la base."""
    print()
    if db_exists:
        warning(
            f"ATTENTION : la base '{dbname}' existe déjà et ses données actuelles "
            f"pourront être écrasées par '{dump_file.name}'."
        )
    else:
        info(
            f"La base '{dbname}' va être créée/restaurée à partir de '{dump_file.name}'."
        )

    reponse = input("Confirmer la restauration ? (o/N) : ").strip().lower()
    return reponse in ("o", "oui")


# =============================================================================
# VÉRIFICATION DE LA BASE
# =============================================================================


def database_exists(dbname: str) -> bool | None:
    """Vérifie si la base dbname existe sur le serveur MySQL.

    Retourne :
        True  si la base existe
        False si la base n'existe pas
        None  en cas d'erreur d'exécution mysql
    """
    cmd = [
        str(MYSQL),
        f"-u{MYSQL_USER}",
        f"-h{MYSQL_HOST}",
        f"--port={MYSQL_PORT}",
    ]

    if MYSQL_PASSWORD:
        cmd.append(f"-p{MYSQL_PASSWORD}")

    requete = (
        "SELECT COUNT(*) "
        "FROM information_schema.SCHEMATA "
        f"WHERE SCHEMA_NAME = '{dbname}';"
    )
    cmd.extend(["-N", "-e", requete])

    result = run(cmd)

    if result.returncode != 0:
        error(f"Erreur lors de la vérification de la base '{dbname}' :")
        message = result.stderr.decode("utf-8", errors="replace").strip()
        if message:
            error(message)
        return None

    output = result.stdout.decode("utf-8", errors="replace").strip()
    return output == "1"


# =============================================================================
# RESTAURATION DE LA BASE
# =============================================================================


def restore_database(dbname: str, dump_file: Path) -> bool:
    """Restaure une base MySQL depuis dump_file via mysql.exe."""
    cmd = [
        str(MYSQL),
        f"-u{MYSQL_USER}",
        f"-h{MYSQL_HOST}",
        f"--port={MYSQL_PORT}",
        "--default-character-set=utf8mb4",
    ]

    if MYSQL_PASSWORD:
        cmd.insert(4, f"-p{MYSQL_PASSWORD}")

    info(f"Restauration de '{dbname}' depuis '{dump_file}'...")

    try:
        with open(dump_file, "rb") as fin:
            process = subprocess.run(
                cmd,
                stdin=fin,
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
            )

        if process.returncode != 0:
            error(f"Erreur lors de la restauration de '{dbname}' :")
            message = process.stderr.decode("utf-8", errors="replace").strip()
            if message:
                error(message)
            return False

        message = process.stderr.decode("utf-8", errors="replace").strip()
        if message:
            warning(message)

        return True

    except Exception as e:
        error(f"Erreur inattendue lors de la restauration de '{dbname}' : {e}")
        return False


# =============================================================================
# PROGRAMME PRINCIPAL
# =============================================================================


def main() -> None:
    print()
    info(f"=== Restauration de la base '{TARGET_DB}' ===")

    if not MYSQL.exists():
        error(f"mysql introuvable :\n{MYSQL}")
        return

    if not BACKUP_FILE.exists():
        error(f"Fichier de sauvegarde introuvable :\n{BACKUP_FILE}")
        return

    if BACKUP_FILE.stat().st_size == 0:
        error(f"Le fichier de sauvegarde est vide :\n{BACKUP_FILE}")
        return

    taille_mo = BACKUP_FILE.stat().st_size / (1024 * 1024)
    info(f"Fichier source : {BACKUP_FILE} ({taille_mo:.2f} Mo)")

    exists = database_exists(TARGET_DB)
    if exists is None:
        return

    if not confirmer_restauration(TARGET_DB, BACKUP_FILE, exists):
        print()
        warning("Restauration annulée par l'utilisateur.")
        return

    print()

    if restore_database(TARGET_DB, BACKUP_FILE):
        exists_after = database_exists(TARGET_DB)
        if exists_after:
            print()
            success(f"Restauration de '{TARGET_DB}' terminée avec succès.")
        elif exists_after is False:
            print()
            warning(
                f"La commande s'est terminée mais la base '{TARGET_DB}' "
                f"n'apparaît pas dans information_schema."
            )
    else:
        print()
        error(f"Échec de la restauration de '{TARGET_DB}'.")


# =============================================================================
# RUN
# =============================================================================

if __name__ == "__main__":
    try:
        main()
    finally:
        input("\nAppuyez sur Entrée pour fermer la fenêtre d'exécution...")