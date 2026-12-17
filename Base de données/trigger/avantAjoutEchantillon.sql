use gsb;

drop trigger if exists avantAjoutEchantillon;



# un visiteur ne peut ajouter des échantillons que dans ses propres visites et si le bilan de la visite est renseigné
# afin de réinitialiser le jeu d'essai, le compte root doit pouvoir ajouter des échantillons dans une visite en respectant les autres règles (bilan renseigné, médicament existant)

# la quantité d'un médicament en échantillon doit être comprise entre 1 et 10
# il ne peut y avoir plus de 10 médicaments en échantillons par visite


delimiter $$
-- Création du trigger avantAjoutEchantillon
create trigger avantAjoutEchantillon
    before insert
    on Echantillon
    for each row
begin

    # vérification sur new.idVisite
    if new.idVisite is null or trim(new.idVisite) = '' then
        SIGNAL sqlstate '45000' set message_text = 'L\'identifiant de la visite n\'est pas transmis';
    end if;

    # vérification de l'identifiant de la visite qui doit faire partie des visites du visiteur connecté

    if (user() = 'root@localhost') then
        if not exists(select 1 from visite where id = new.idVisite) then
            SIGNAL sqlstate '45000' set message_text = 'L\'identifiant de la visite n\'existe pas';
        end if;
    else
        if not exists(select 1 from mesVisites where id = new.idVisite) then
            SIGNAL sqlstate '45000' set message_text = 'L\'identifiant de la visite n\'existe pas';
        end if;
    end if;

    # le bilan de la visite doit être renseigné
    if exists(select 1 from visite where id = new.idVisite and bilan is null) then
        SIGNAL sqlstate '45000' set message_text =
                'Cette visite ne peut pas contenir d''échantillon, son bilan n''est pas renseignée';
    end if;

    # le paramètre new.idMedicament doit être renseigné et correspondre à un médicament
    if new.idMedicament is null or trim(new.idMedicament) = '' then
        SIGNAL sqlstate '45000' set message_text = 'Vous n''avez pas indiqué le premier médicament présenté';
    end if;

    if not exists(select 1 from medicament where id = new.idMedicament) then
        SIGNAL sqlstate '45000' set message_text = 'Ce médicament n''existe pas';
    end if;

    # contrôle sur la quantité
    if new.quantite is null then
        SIGNAL sqlstate '45000' set message_text = 'La quantité n''est pas transmise';
    end if;

    if new.quantite not between 1 and 10 then
        SIGNAL sqlstate '45000' set message_text = 'La quantité n''est pas conforme';
    end if;

    # controle de la limite de 10 médicaments en échantillons
    if (select count(*) from gsb.echantillon where idVisite = new.idVisite) = 10 then
        SIGNAL sqlstate '45000' set message_text =
                'Le quota de médicaments fournis en échantillons ne peut dépasser 10';
    end if;
end;

$$