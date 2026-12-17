use gsb;

drop procedure if exists enregistrerBilanVisite;

# enregistrer le bilan d'une visite

-- création de la procédure enregistrerBilanVisite

delimiter $$

create procedure enregistrerBilanVisite(_idVisite int, _bilan text, _premierMedicament varchar(10), _secondMedicament varchar(10))
    sql security definer
begin
    update visite
    set bilan             = _bilan,
        premierMedicament = _premierMedicament,
        secondMedicament  = _secondMedicament
    where id = _idVisite;
    if row_count() = 0 then
        signal sqlstate '45000' set message_text = 'L''identifiant de la visite n''existe pas';
    end if;
end$$

delimiter ;

