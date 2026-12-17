use gsb;

drop trigger if exists avantMajPraticien;

# Avant de modifier un praticien, on vérifie que  :
#         le praticien appartient au visiteur connecté
#         l'identifiant du praticien n'est pas modifié
#         les données modifiées respectent les mêmes règles que lors de l'ajout d'un praticienn


# réalise les mêmes vérifications que le déclencheur avant insertion, mais uniquement sur les champs modifiés
# pour détecter si un champ est modifié il faut éviter le test if new.x != old.x
# Car la valeur null pose problème : toute comparaison avec null retourne null, qui est traité comme false dans une condition if
# Il faut utiliser l'opérateur <=> : if not (new.x <=> old.x) then
# Pour les champs nom et prenom, il faudra en plus tenir compte de la casse (par défaut mySQL ignore la casse dans les comparaisons de chaînes de caractères)
# Pour cela il suffit de préciser un collation binaire lors de la comparaison
#  if not (new.nom COLLATE utf8mb4_bin <=> old.nom COLLATE utf8mb4_bin) then



delimiter $$

-- Création du trigger avantMajPraticien
create trigger avantMajPraticien
    before update
    on praticien
    for each row
begin

    # l'identifiant du praticien ne doit pas être modifié
    if new.id <> old.id then
        signal sqlstate '45000' set message_text = 'L''identifiant du praticien ne peut pas être modifié';
    end if;

    # vérification et mise en forme du nom
    if not (new.nom COLLATE utf8mb4_bin <=> old.nom COLLATE utf8mb4_bin) then

        if new.nom is null or char_length(trim(new.nom)) = 0 then
            signal sqlstate '45000' set message_text = 'le nom ne peut pas être vide';
        end if;

        if char_length(new.nom) not between 3 and 25 then
            signal sqlstate '45000' set message_text = 'le nom doit comporter entre 3 et 25 caractères';
        end if;

        if not new.nom regexp
               '^[a-zA-ZéÉèÈàÀçÇùÙâÂêÊîÎôÔûÛäÄëËïÏöÖüÜÿŸœŒ]+([ ''-][a-zA-ZéÉèÈàÀçÇùÙâÂêÊîÎôÔûÛäÄëËïÏöÖüÜÿŸœŒ]+)*$' then
            signal sqlstate '45000' set message_text = 'nom invalide : format incorrect';
        end if;

        set new.nom = miseEnFormeNomPrenom(new.nom);
    end if;

    # vérification et mise en forme du prénom
    if not (new.prenom COLLATE utf8mb4_bin <=> old.prenom COLLATE utf8mb4_bin) then
        if new.prenom is null or char_length(trim(new.prenom)) = 0 then
            signal sqlstate '45000' set message_text = 'le prénom ne peut pas être vide';
        end if;

        if char_length(new.prenom) not between 3 and 30 then
            signal sqlstate '45000' set message_text = 'le prénom doit comporter entre 3 et 30 caractères';
        end if;

        if not new.prenom regexp
               '^[a-zA-ZéÉèÈàÀçÇùÙâÂêÊîÎôÔûÛäÄëËïÏöÖüÜÿŸœŒ]+([ ''-][a-zA-ZéÉèÈàÀçÇùÙâÂêÊîÎôÔûÛäÄëËïÏöÖüÜÿŸœŒ]+)*$' then
            signal sqlstate '45000' set message_text = 'prénom invalide : format incorrect';
        end if;

        set new.prenom = miseEnFormeNomPrenom(new.prenom);
    end if;

    # vérification code postal / ville
    if not (new.codepostal <=> old.codepostal and  new.ville COLLATE utf8mb4_bin <=> old.ville COLLATE utf8mb4_bin) then
        if new.codepostal is null or trim(new.codepostal) = ''
            or new.ville is null or trim(new.ville) = '' then
            signal sqlstate '45000' set message_text = 'le code postal et la ville ne peuvent pas être vides';
        end if;

        if not exists(select 1 from mesVilles where codepostal = new.codepostal and nom = new.ville) then
            signal sqlstate '45000' set message_text = 'code postal et ville ne correspondent pas aux villes gérées';
        end if;
    end if;

    # vérification type praticien
    if not (new.idtype <=> old.idtype) then
        if new.idtype is null or trim(new.idtype) = '' then
            signal sqlstate '45000' set message_text = 'le type de praticien ne peut pas être vide';
        end if;

        if not exists(select 1 from typepraticien where id = new.idtype) then
            signal sqlstate '45000' set message_text = 'ce type de praticien n''existe pas';
        end if;
    end if;

    # vérification unicité email
    if not (new.email <=> old.email) then
        if new.email is null or trim(new.email) = '' then
            signal sqlstate '45000' set message_text = 'l''email ne peut pas être vide';
        end if;

        if exists(select 1 from praticien where email = new.email and id <> old.id) then
            signal sqlstate '45000' set message_text = 'cet email est déjà utilisé par un autre praticien';
        end if;
    end if;

    # vérification unicité téléphone
    if not (new.telephone <=> old.telephone) then
        if new.telephone is null or trim(new.telephone) = '' then
            signal sqlstate '45000' set message_text = 'le téléphone ne peut pas être vide';
        end if;

        if exists(select 1 from praticien where telephone = new.telephone and id <> old.id) then
            signal sqlstate '45000' set message_text = 'ce numéro de téléphone est déjà utilisé par un autre praticien';
        end if;
    end if;

    # vérification spécialité (peut être null)
    if not (new.idspecialite <=> old.idspecialite) then
        if new.idspecialite is not null and not exists(select 1 from specialite where id = new.idspecialite) then
            signal sqlstate '45000' set message_text = 'cette spécialité n''existe pas';
        end if;
    end if;

end;

$$