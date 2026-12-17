use gsb;

drop trigger if exists avantAjoutVisite;


delimiter $$

# une visite peut se trouver dans trois états :
#    programmée (seule la date , le praticien et le visiteur sont renseignés et la date n'est pas dépassée)
#    réalisée  : la date est maintenant dépassée, elle peut être clôturée en renseignant le bilan, les médicaments et les échantillons
#    clôturée  : plus rien n'est modifiable

# lors de la programmation d'une visite (création) d'une visite il faut vérifier les contraintes suivantes :
# un visiteur ne peut visiter que les praticiens qui résident dans le même département
# le bilan et les médicaments qui seront présentés ne peuvent pas être renseignés lors de la création de la visite
# il ne peut y avoir qu'une visite programmée par praticien (hors visite clôturée : avec bilan enregistré)
# une visite doit être programmée au moins une heure à l'avance
# une visite ne peut être programmée plus de deux mois à l'avance
# une visite ne peut se faire le dimanche
# la plage horaire de prise de rendez-vous est fixée entre 8 heures et 19 heures compris
# il doit y avoir au moins deux heures d'écart entre deux visites

# les champs idVisiteur, idPRaticien, dateEtHeure sont obligatoires
# les champs bilan, premierMedicament, secondMEdicament ne doivent pas être renseignés

# pour construire le jeu d'essai, il faut permettre à root de créer des visites dont la date est dépassée
# et dans ce cas le praticien doit être dans le secteur du visiteur concerné

-- Création du trigger avantAjoutVisite
create trigger avantAjoutVisite
    before insert
    on Visite
    for each row
begin

    # Vérification des champs obligatoires


    if new.idVisiteur is null then
        SIGNAL sqlstate '45000' set message_text = 'L''identifiant du visiteur n''est pas renseigné';
    end if;

    if new.idpraticien is null then
        signal sqlstate '45000'
            set message_text = 'l''identifiant du praticien n''est pas renseigné';
    end if;

    if new.dateetheure is null then
        signal sqlstate '45000'
            set message_text = 'la date et l''heure de la visite doivent être renseignées';
    end if;

    # Vérification que les champs bilan, premierMedicament et secondMedicament ne sont pas renseignés
    if new.premierMedicament is not null or new.secondMedicament is not null or new.bilan is not null then
        SIGNAL sqlstate '45000' set message_text =
                'le bilan et les médicaments présentés ne peuvent être renseignés lors de la programmation d''une visite';
    end if;

    # vérification de l'utilisateur
    # si root alors idVisiteur doit exister et idPraticien situé dans le même département que idVisiteur
    if user() = 'root@localhost'  then
        if not exists(select 1 from visiteur where id = new.idVisiteur) then
            SIGNAL sqlstate '45000' set message_text =
                    'Ce visiteur n''existe pas';
        end if;
        if not exists (select 1 from praticien where id = new.idpraticien
              and substring(codepostal,1,2) = (select iddepartement from visiteur where id = new.idvisiteur) ) then
            signal sqlstate '45000'
                set message_text = 'le praticien doit être dans le département du visiteur';
        end if;
    else
        # vérification que le visiteur connecté est bien celui indiqué dans la visite
        if new.idVisiteur <> (select id from leVisiteur) then
            SIGNAL sqlstate '45000' set message_text =
                'Vous ne pouvez pas programmer une visite pour un autre visiteur';
        end if;
        # Vérification que le praticien appartient aux praticiens du visiteur connecté
        if not exists(select 1 from mespraticiens where id = new.idPraticien) then
            SIGNAL sqlstate '45000' set message_text = 'Ce praticien n''est pas dans le secteur du visiteur';
        end if;
    end if;

    # vérification du motif
    if not exists(select 1 from motif where id = new.idMotif) then
        SIGNAL sqlstate '45000' set message_text = 'Ce motif n''existe pas';
    end if;

    # vérification de la date et de l'heure de la visite

    # dans au moins 1 heure sauf pour le compte root
    if new.dateEtHeure < now() + interval 1 hour and user() != 'root@localhost' then
        SIGNAL sqlstate '45000' set message_text =
                'Il n''est pas possible de programmer un rendez-vous dans moins d''une heure';
    end if;

    # pas plus de 2 mois à l'avance
    if new.dateEtHeure > now() + interval 2 month then
        SIGNAL sqlstate '45000' set message_text = 'Une visite ne peut être programmée plus de 2 mois à l''avance';
    end if;

    # pas le dimanche
    if WeekDay(new.dateEtHeure) = 6 then
        SIGNAL sqlstate '45000' set message_text = 'Une visite ne peut pas se dérouler un dimanche';
    end if;

    # entre 8 et 19 heures
    if time(new.dateEtHeure) not between time('08:00:00') and time('19:00:00') then
        SIGNAL sqlstate '45000' set message_text = 'Une visite doit se situer entre 8 et 19 heures';
    end if;


    # au moins deux heures entre chaque visite du visiteur
	if exists (
		select 1
		from visite
		where idvisiteur = new.idvisiteur
		  and id <> coalesce(new.id, 0)
		  and abs(timestampdiff(minute, new.dateetheure, dateetheure)) < 120
	) then
		signal sqlstate '45000' set message_text = 'Il faut au moins deux heures d''écart entre deux visites';
	end if;


    # une seule visite programmée par praticien
    if exists(select 1 from mesVisites where idPraticien = new.idPraticien and bilan is null) then
        SIGNAL sqlstate '45000' set message_text = 'Une visite non clôturée existe déjà pour ce praticien';
    end if;
end;

$$