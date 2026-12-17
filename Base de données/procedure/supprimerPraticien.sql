use gsb;

drop procedure if exists supprimerPraticien;

# supprimer un praticien

-- création de la procédure supprimerPraticien

delimiter $$

create procedure supprimerPraticien(_idPraticien int)
    sql security definer
begin
    delete
    from praticien
    where id = _idPraticien;
    if row_count() = 0 then
        signal sqlstate '45000' set message_text = 'L''identifiant du praticien n''existe pas';
    end if;
end$$

delimiter ;

