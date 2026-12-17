use gsb;

drop procedure if exists modifierRendezVous;

# modifier la planification d'une visite

-- création de la procédure modifierRendezVous

delimiter $$

create procedure modifierRendezVous(_idVisite int, _dateEtHeure datetime)
    sql security definer
begin
    update visite
    set dateEtHeure = _dateEtHeure
    where id = _idVisite;
    if row_count() = 0 then
        signal sqlstate '45000' set message_text = 'L''identifiant de la visite n''existe pas';
    end if;
end$$

delimiter ;

