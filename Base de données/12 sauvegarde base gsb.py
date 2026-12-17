import re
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

MYSQLDUMP = Path(r"C:\wamp64\bin\mysql\mysql9.7.4\bin\mysqldump.exe")
MYSQL = Path(r"C:\wamp64\bin\mysql\mysql9.7.4\bin\mysql.exe")

MYSQL_USER = "root"
MYSQL_PASSWORD = ""
MYSQL_HOST = "localhost"
MYSQL_PORT = "3306"

BACKUP_DIR = Path(__file__).resolve().parent / "backup"
BACKUP_DIR.mkdir(parents=True, exist_ok=True)


# =============================================================================
# OUTILS
# =============================================================================


def run(cmd: list[str]) -> subprocess.CompletedProcess:
    """Exécute une commande système et retourne stdout/stderr en binaire."""
    return subprocess.run(
        cmd,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
    )


def safe_unlink(path: Path) -> None:
    """Supprime un fichier s'il existe."""
    try:
        if path.exists():
            path.unlink()
    except Exception as e:
        warning(f"Impossible de supprimer '{path}' : {e}")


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
# NETTOYAGE DU DUMP
# =============================================================================


def nettoyer_definer(data: bytes) -> bytes:
    """Supprime les clauses DEFINER des fichiers SQL."""
    pattern = rb"DEFINER=`[^`]+`@`[^`]+`"
    return re.sub(pattern, b"", data)


# =============================================================================
# SAUVEGARDE DE LA BASE
# =============================================================================


def backup_database(dbname: str) -> bool:
    """Sauvegarde une base MySQL vers BACKUP_DIR/<dbname>.sql via mysqldump."""
    temp_file = BACKUP_DIR / f"{dbname}_tmp.sql"
    final_file = BACKUP_DIR / f"{dbname}.sql"

    safe_unlink(temp_file)

    cmd = [
        str(MYSQLDUMP),
        f"-u{MYSQL_USER}",
        f"-h{MYSQL_HOST}",
        f"--port={MYSQL_PORT}",
        "--databases",
        "--add-drop-database",
        "--routines",
        "--events",
        "--triggers",
        "--single-transaction",
        "--set-gtid-purged=OFF",
        dbname,
    ]

    if MYSQL_PASSWORD:
        cmd.insert(4, f"-p{MYSQL_PASSWORD}")

    info(f"Sauvegarde de '{dbname}'...")

    try:
        process = subprocess.run(
            cmd,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
        )

        if process.returncode != 0:
            error(f"Erreur sauvegarde : {dbname}")
            message = process.stderr.decode("utf-8", errors="replace").strip()
            if message:
                error(message)
            safe_unlink(temp_file)
            return False

        if not process.stdout:
            error(f"mysqldump n'a produit aucune donnée pour '{dbname}'.")
            safe_unlink(temp_file)
            return False

        dump = nettoyer_definer(process.stdout)

        with open(temp_file, "wb") as fout:
            fout.write(dump)

        safe_unlink(final_file)
        temp_file.replace(final_file)

        if final_file.exists():
            taille = final_file.stat().st_size
            taille_mo = taille / (1024 * 1024)
            success(f"{dbname} sauvegardée -> {final_file}")
            info(f"Taille : {taille_mo:.2f} Mo")
            return True

        error(f"Le fichier n'a pas été créé pour '{dbname}'.")
        return False

    except Exception as e:
        error(f"Erreur inattendue lors de la sauvegarde de '{dbname}' : {e}")
        safe_unlink(temp_file)
        return False


# =============================================================================
# PROGRAMME PRINCIPAL
# =============================================================================


def main() -> None:
    print()
    info(f"=== Sauvegarde de la base '{TARGET_DB}' ===")

    if not MYSQLDUMP.exists():
        error(f"mysqldump introuvable :\n{MYSQLDUMP}")
        return

    if not MYSQL.exists():
        error(f"mysql introuvable :\n{MYSQL}")
        return

    info(f"Dossier de sauvegarde : {BACKUP_DIR}")
    info(f"Vérification de l'existence de la base '{TARGET_DB}'...")

    exists = database_exists(TARGET_DB)
    if exists is None:
        return
    if not exists:
        error(f"La base '{TARGET_DB}' n'existe pas sur le serveur MySQL.")
        return

    success(f"La base '{TARGET_DB}' existe.")
    print()

    if backup_database(TARGET_DB):
        print()
        success(f"Sauvegarde de '{TARGET_DB}' terminée.")
    else:
        print()
        error(f"Échec de la sauvegarde de '{TARGET_DB}'.")


# =============================================================================
# RUN
# =============================================================================

if __name__ == "__main__":
    try:
        main()
    finally:
        input("\nAppuyez sur Entrée pour fermer la fenêtre d'exécution...")