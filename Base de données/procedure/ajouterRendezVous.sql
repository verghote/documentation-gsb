use gsb;

drop procedure if exists ajouterRendezVous;

# ajouter un rendez-vous

-- création de la procédure ajouterRendezVous

delimiter $$

create procedure ajouterRendezVous(_idPraticien int, _idMotif int, _dateEtHeure datetime)
    sql security definer
begin
    # ajout dans la table visite : l'id du visiteur est récupérée à partir de la vue leVisiteur
    insert into visite (idVisiteur, idPraticien, idMotif, dateEtHeure)
    values ((select id from levisiteur), _idPraticien, _idMotif, _dateEtHeure);
end$$

delimiter ;
