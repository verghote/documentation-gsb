use gsb;

drop procedure if exists modifierPraticien;

# modifier un praticien
# un champ optionnel ne pose pas de problème ici car le paramètre correspondant ici idSpecialite contient Null

-- création de la procédure modifierPraticien

delimiter $$

create procedure modifierPraticien(_id int, _nom varchar(25), _prenom varchar(30), _rue varchar(50), _codePostal varchar(5),
                                   _ville varchar(25), _telephone varchar(14), _email varchar(75), _idType varchar(3),
                                   _idSpecialite varchar(5))
    sql security definer
begin
    update praticien
    set nom          = _nom,
        prenom       = _prenom,
        rue          = _rue,
        codePostal   = _codePostal,
        ville        = _ville,
        telephone    = _telephone,
        email        = _email,
        idType       = _idType,
        idSpecialite = _idSpecialite
    where id = _id;
    if row_count() = 0 then
        signal sqlstate '45000' set message_text = 'L''identifiant du praticien n''existe pas';
    end if;
end$$

delimiter ;

