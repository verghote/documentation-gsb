use gsb;

drop trigger if exists avantAjoutPraticien;

# Ce déclencheur vérifie les données avant l'ajout d'un praticien dans la table Praticien
# Il vérifie que :
#         le nom doit être composé de 3 à 25 caractères
#         le prénom doit être composé de 3 à 30 caractères,
#         nom et prénom se composent de groupes de lettres éventuellement accentuées, séparés par un espace, ou une apostrophe ou un tiret'
#         le couple code postal/ville correspond à une ville gérée par le visiteur
#         le type de praticien est renseigné et il existe bien dans la table typepraticien,
#         l'email et le téléphone sont renseignés, ils respectent leur format et sont uniques dans la table praticien,
#         la spécialité (si renseignée) existe bien dans la table specialite.
# Il met en forme le nom et le prénom à l'aide de la fonction stockée miseEnFormeNomPrenom(x)
#          exemple : set new.nom = miseEnFormeNomPrenom(new.nom);

delimiter $$

-- Création du trigger avantAjoutPraticien
create trigger avantAjoutPraticien
    before insert
    on Praticien
    for each row
begin

    # Vérification sur le nom
    if char_length(new.nom) not between 3 and 25 then
        signal sqlstate '45000' set message_text = 'Le nom doit comporter entre 3 et 25 caractères';
    end if;

    if not new.nom regexp
           '^[a-zA-ZéÉèÈàÀçÇùÙâÂêÊîÎôÔûÛäÄëËïÏöÖüÜÿŸœŒ]+([ ''-][a-zA-ZéÉèÈàÀçÇùÙâÂêÊîÎôÔûÛäÄëËïÏöÖüÜÿŸœŒ]+)*$' then
        signal sqlstate '45000' set message_text = 'nom invalide : format incorrect';
    end if;

    # Mise en forme du nom
    set new.nom = miseEnFormeNomPrenom(new.nom);

    # Vérification sur le prénom

    if char_length(new.prenom) not between 3 and 30 then
        signal sqlstate '45000' set message_text = 'Le prénom doit comporter entre 3 et 30 caractères';
    end if;

    if not new.prenom regexp
           '^[a-zA-ZéÉèÈàÀçÇùÙâÂêÊîÎôÔûÛäÄëËïÏöÖüÜÿŸœŒ]+([ ''-][a-zA-ZéÉèÈàÀçÇùÙâÂêÊîÎôÔûÛäÄëËïÏöÖüÜÿŸœŒ]+)*$' then
        signal sqlstate '45000' set message_text = 'prénom invalide : format incorrect';
    end if;

    # Mise en forme du prénom
    set new.prenom = miseEnFormeNomPrenom(new.prenom);

    # le code postal et la ville doivent être valide
    if not exists(select 1 from mesVilles where codePostal = new.codePostal and nom = new.ville) then
        SIGNAL sqlstate '45000' set message_text = 'Cette ville n''est pas dans votre secteur';
    end if;

    # Vérification type de praticien
    if new.idType is null then
        signal sqlstate '45000' set message_text = 'Le type de praticien doit être renseigné';
    end if;

    if not exists(select 1 from typepraticien where id = new.idType) then
        signal sqlstate '45000' set message_text = 'Le type de praticien indiqué n''existe pas';
    end if;

    # Vérification email renseigné, format et unicité
    if new.email is null or new.email = '' then
        signal sqlstate '45000' set message_text = 'L''email doit être renseigné';
    end if;

    if not new.email regexp '^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$' then
        signal sqlstate '45000' set message_text = 'Email invalide : format incorrect';
    end if;

    if exists(select 1 from praticien where email = new.email) then
        signal sqlstate '45000' set message_text = 'Cet email est déjà utilisé par un praticien';
    end if;

    # Vérification téléphone renseigné, format et unicité
    if new.telephone is null or new.telephone = '' then
        signal sqlstate '45000' set message_text = 'Le numéro de téléphone doit être renseigné';
    end if;

    if not new.telephone regexp '^[0-9]{2}( [0-9]{2}){4}$' then
        signal sqlstate '45000' set message_text = 'Numéro de téléphone invalide : format incorrect';
    end if;

    if exists(select 1 from praticien where telephone = new.telephone) then
        signal sqlstate '45000' set message_text = 'Ce numéro de téléphone est déjà utilisé par un praticien';
    end if;

    # contrôle sur la spécialité
    if new.idSpecialite is not null then
        if not exists(select 1 from specialite where id = new.idSpecialite) then
            SIGNAL sqlstate '45000' set message_text = 'Cette spécialité n''existe pas';
        end if;
    end if;

end

$$

