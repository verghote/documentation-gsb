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
    print(Fore.CYAN + msg)


# =============================================================================
# CONFIGURATION
# =============================================================================

SCRIPT_DIR = Path(__file__).resolve().parent
CONTROLE_FILE = "14 test de controle.sql"

DB_CONFIG = {
    "host": "localhost",
    "port": 3306,
    "user": "root",
    "password": "",
    "database": "gsb",
    "charset": "utf8mb4",
    "collation": "utf8mb4_unicode_ci",
}


# =============================================================================
# EXECUTION SQL
# =============================================================================


def decouper_instructions_sql(contenu_sql: str) -> list[tuple[list[str], str]]:
    """
    Découpe un script SQL en couples (commentaires_precedents, requete)
    en gérant DELIMITER.
    """
    instructions: list[tuple[list[str], str]] = []
    delimiteur = ";"
    tampon: list[str] = []
    commentaires_courants: list[str] = []

    for ligne in contenu_sql.splitlines():
        ligne_epuree = ligne.strip()

        if not ligne_epuree or ligne_epuree.startswith("#"):
            continue

        if ligne_epuree.startswith("--"):
            texte = ligne_epuree[2:].lstrip()
            if texte:
                commentaires_courants.append(texte)
            continue

        if ligne_epuree.upper().startswith("DELIMITER "):
            nouveau_delim = ligne_epuree.split(None, 1)[1].strip()
            reste = "".join(tampon).strip()
            if reste:
                instructions.append((list(commentaires_courants), reste))
                commentaires_courants.clear()
                tampon.clear()
            delimiteur = nouveau_delim
            continue

        tampon.append(ligne + "\n")
        texte_courant = "".join(tampon).strip()

        if texte_courant.endswith(delimiteur):
            ordre = texte_courant[: -len(delimiteur)].strip()
            if ordre:
                instructions.append((list(commentaires_courants), ordre))
                commentaires_courants.clear()
            tampon.clear()

    reste_final = "".join(tampon).strip()
    if reste_final:
        instructions.append((list(commentaires_courants), reste_final))

    return instructions


def formater_ligne(ligne: tuple) -> str:
    """Formate une ligne de résultat SQL de façon lisible."""
    valeurs = ["NULL" if val is None else str(val) for val in ligne]
    return " | ".join(valeurs)


def afficher_resultat_requete(cursor) -> None:
    """Affiche les lignes retournées par un SELECT."""
    if cursor.with_rows:
        colonnes = [desc[0] for desc in cursor.description] if cursor.description else []
        lignes = cursor.fetchall()

        if colonnes:
            info("    Colonnes : " + " | ".join(colonnes))

        for ligne in lignes:
            print("      " + formater_ligne(ligne))


def executer_controle_sql(conn, chemin_sql: Path) -> list[tuple[int, int, str, str]]:
    """
    Exécute chaque requête de controle.sql séparément en affichant ses commentaires juste avant.
    Retourne la liste des erreurs : (num_requete, errno, msg, requete).
    """
    erreurs: list[tuple[int, int, str, str]] = []

    contenu_sql = chemin_sql.read_text(encoding="utf-8-sig")

    blocs = decouper_instructions_sql(contenu_sql)
    if not blocs:
        warning("Le fichier controle.sql ne contient aucune requête exécutable.")
        return erreurs

    info(f"{len(blocs)} requête(s) détectée(s) dans '{chemin_sql.name}'.\n")

    with conn.cursor() as cursor:
        for num, (commentaires, requete) in enumerate(blocs, start=1):
            if commentaires:
                print()
                for com in commentaires:
                    print(com)

            try:
                cursor.execute(requete)
                afficher_resultat_requete(cursor)
            except mysql.connector.Error as err:
                errno = err.errno if err.errno is not None else -1
                msg = err.msg if err.msg is not None else str(err)
                erreurs.append((num, errno, msg, requete))
                success(f"[{num}] Rejetée (code {errno}) : {msg}")

    return erreurs


def main() -> None:
    print()
    info("Test de controle sur la base de données gsb.sql")

    chemin_controle = SCRIPT_DIR / CONTROLE_FILE

    if not chemin_controle.is_file():
        error(f"Fichier de test introuvable : {chemin_controle}")
        return

    success(f"Fichier de test utilisé : {chemin_controle}")

    try:
        conn = mysql.connector.connect(**DB_CONFIG)
        success(f"Connecté au serveur MySQL/MariaDB ({conn.server_info})\n")
    except mysql.connector.Error as err:
        error(f"Impossible de se connecter à la base : {err.msg}")
        return

    try:
        erreurs = executer_controle_sql(conn, chemin_controle)
        conn.rollback()
        print()
        info(f"Bilan : {len(erreurs)} requête(s) rejetée(s) avec erreur.")
    except Exception as exc:
        conn.rollback()
        error(f"Erreur inattendue : {exc}")
    finally:
        conn.close()
        info("Connexion fermée.")


if __name__ == "__main__":
    try:
        main()
    finally:
        input("\nAppuyez sur Entrée pour fermer...")