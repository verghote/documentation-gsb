use gsb;

drop procedure if exists supprimerRendezVous;

# supprimer une visite (rendez-vous)

-- création de la procédure supprimerRendezVous

delimiter $$

create procedure supprimerRendezVous(_idVisite int)
    sql security definer
begin
    delete from visite where id = _idVisite;
    if row_count() = 0 then
        signal sqlstate '45000' set message_text = 'L''identifiant de la visite n''existe pas';
    end if;
end$$

delimiter ;

