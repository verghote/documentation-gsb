use gsb;

drop procedure if exists ajouterEchantillon;

# Ajoute un échantillon lors d'une visite
# Si l'échantillon existe déjà pour la même visite, alors on ajoute la quantité à celle déjà présente sinon on ajoute une nouvelle ligne
# La quantité doit être comprise entre 1 et 10
# Un message d'erreur est signalé si l'identifiant de la visite n'est pas transmis, si le médicament n'est pas renseigné ou si la quantité n'est pas conforme

-- Création de la procédure ajouterEchantillon

delimiter $$

create procedure ajouterEchantillon(_idVisite int, _idMedicament varchar(10), _quantite int)
    sql security definer
begin
    if _idVisite is null then
        signal sqlstate '45000' set message_text = 'L''identifiant de la visite n''est pas transmis';
    end if;

    if _idMedicament is null or trim(_idMedicament) = '' then
        signal sqlstate '45000' set message_text = 'Vous n''avez pas renseigné le médicament fourni en échantillon';
    end if;

    if _quantite is null then
        signal sqlstate '45000' set message_text = 'La quantité n''est pas transmise';
    end if;

    if _quantite not between 1 and 10 then
        signal sqlstate '45000' set message_text = 'La quantité n''est pas conforme';
    end if;

    if exists(select 1
              from echantillon
              where idVisite = _idVisite
                and idMedicament = _idMedicament) then
        update echantillon
        set quantite = quantite + _quantite
        where idVisite = _idVisite
          and idMedicament = _idMedicament;
    else
        insert into echantillon(idVisite, idMedicament, quantite)
        values (_idVisite, _idMedicament, _quantite);
    end if;
end$$

delimiter ;

