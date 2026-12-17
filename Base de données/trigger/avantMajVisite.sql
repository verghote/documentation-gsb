use gsb;

drop trigger if exists avantMajVisite;

# première règle
#   trois champs ne sont pas modifiables : id, idPraticien et idVisiteur

# seconde règle
#    Si la visite est close (bilan déjà renseigné) plus aucun champ ne doit être modifiable

# troisième règle : si on arrive ici on sait que la visite n'est pas close dont le bilan non renseigné
#                  Pourquoi ? si c'était le cas la règle deux ne serait pas respectée
# si la date est modifiée elle doit respecter les 4 règles vues en création :
#    entre 8 et 19 heures hors dimanche,
#    au plus tard dans les deux mois
#    séparée d'au moins deux heures de la suivante ou de la précédente
#    au plus tôt dans une heure

# 4ème règle

# si la visite n'est pas encore réalisée  (DateEtHeure > Now)
#     les champs bilan, premierMedicament et SecondMedicament ne sont pas modifiables (ils doivent rester non renseignés)

#
# sinon (la visite peut être clôturée)
#     Le bilan doit être renseigné si la colonne premierMedicament ou la colonne secondMedicament est renseigné
# 	   si le bilan est renseigné le premier médicament doit être renseigné et sa valeur doit être différente du second médicament

delimiter $$

-- Création du trigger avantMajVisite
create trigger avantMajVisite
    before update
    on Visite
    for each row
begin

    declare datechange boolean;
    declare medicalchange boolean;

    # vérification que la visite appartient au visiteur connecté
    if not exists(select 1 from mesVisites where id = old.id) and user() != 'root@localhost' then
        SIGNAL sqlstate '45000' set message_text = 'Cette visite ne vous concerne pas';
    end if;

    # détection des changements
    set datechange = not (new.dateEtHeure <=> old.dateEtHeure);
    set medicalchange =
            not (new.bilan <=> old.bilan)
                or not (new.premierMedicament <=> old.premierMedicament)
                or not (new.secondMedicament <=> old.secondMedicament);

    # ===== validations générales =====
    if new.id <> old.id
        or new.idVisiteur <> old.idVisiteur
        or new.idPraticien <> old.idPraticien
        or new.idMotif <> old.idMotif then
        signal sqlstate '45000' set message_text = 'un champ non modifiable a été modifié';
    end if;

    if old.bilan is not null then
        signal sqlstate '45000' set message_text = 'une visite clôturée ne peut plus être modifiée';
    end if;

    if datechange and medicalchange then
        signal sqlstate '45000' set message_text = 'impossible de modifier la date et le bilan en même temps';
    end if;

    # ===== validations métier =====

    # validation de la date
    if datechange then
        if new.dateEtHeure < now() + interval 1 hour then
            signal sqlstate '45000' set message_text = 'impossible de reprogrammer dans moins d''une heure';
        end if;

        if new.dateEtHeure > now() + interval 2 month then
            signal sqlstate '45000' set message_text = 'une visite ne peut être fixée à plus de deux mois';
        end if;

        if weekday(new.dateEtHeure) = 6 then
            signal sqlstate '45000' set message_text = 'la nouvelle date tombe un dimanche';
        end if;

        if time(new.dateEtHeure) < '08:00:00' or time(new.dateEtHeure) > '19:00:00' then
            signal sqlstate '45000' set message_text = 'la visite doit être entre 8h00 et 19h00';
        end if;

        if exists (select 1
                   from visite v
                   where v.idVisiteur = new.idVisiteur
                     and v.id <> new.id
                     and abs(timestampdiff(minute, new.dateEtHeure, v.dateEtHeure)) < 120) then
            signal sqlstate '45000' set message_text = 'deux heures pleines minimum entre deux visites';
        end if;
    end if;

    # validation du bilan et des médicaments
    if medicalchange then
        # normaliser le second médicament : chaîne vide => NULL
        if new.secondMedicament is not null and trim(new.secondMedicament) = '' then
            set new.secondMedicament = null;
        end if;
        # bilan obligatoire
        if new.bilan is null or trim(new.bilan) = '' then
            signal sqlstate '45000' set message_text = 'un bilan doit être renseigné';
        end if;

        # premier médicament obligatoire
        if new.premierMedicament is null or trim(new.premierMedicament) = '' then
            signal sqlstate '45000' set message_text = 'le premier médicament doit être renseigné';
        end if;

        # premier médicament doit exister
        if not exists (select 1 from medicament where id = new.premierMedicament) then
            signal sqlstate '45000' set message_text = 'le premier médicament n''existe pas';
        end if;

        # second médicament facultatif mais doit être différent et exister
        if new.secondMedicament is not null then
            if new.secondMedicament = new.premierMedicament then
                signal sqlstate '45000' set message_text = 'le second médicament doit être différent du premier';
            end if;
            if not exists (select 1 from medicament where id = new.secondMedicament) then
                signal sqlstate '45000' set message_text = 'le second médicament n''existe pas';
            end if;
        end if;

        # la visite ne peut être complétée qu'après sa réalisation
        if new.dateEtHeure > now() then
            signal sqlstate '45000' set message_text = 'une visite ne peut être complétée qu''après sa réalisation';
        end if;
    end if;

end;

$$