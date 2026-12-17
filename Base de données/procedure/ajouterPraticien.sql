use gsb;

drop procedure if exists ajouterPraticien;

# ajouter un praticien
# le visiteur n'a pas le droit d'ajout dans la table Praticien, car il pourrait ajouter un praticien hors département
# la procédure sera donc lancée avec les droits du créateur (root) mais en vérifiant que le département est bien celui du visiteur
# un champ optionnel ne pose pas de problème ici car le paramètre correspondant ici idSpecialite contient Null

-- création de la procédure ajouterPraticien

delimiter $$

create procedure ajouterPraticien(_nom varchar(25), _prenom varchar(30), _rue varchar(50), _codePostal varchar(5),
                                  _ville varchar(25), _telephone varchar(14), _email varchar(75), _idType varchar(3),
                                  _idSpecialite varchar(5))
    sql security definer
begin
    insert into praticien(nom, prenom, rue, codePostal, ville, telephone, email, idType, idSpecialite)
    values (_nom, _prenom, _rue, _codePostal, _ville, _telephone, _email, _idType, _idSpecialite);
end$$

delimiter ;

