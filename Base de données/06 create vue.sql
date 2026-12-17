-- création des vues dynamiques affichant uniquement les informations concernant le visiteur connecté
# script à lancer aveç le compte root

use gsb;

-- Création de la vue leVisiteur(id, nom, prenom, idDepartement)

create or replace view leVisiteur(id, nomPrenom, idDepartement) as
    select id, concat(nom, ' ', prenom), idDepartement
	from visiteur
     where concat(visiteur.id, '@localhost') = user();

# récupérer les praticiens gérés par le visiteur connecté
# un praticien qui réside dans le département x (2 premiers caractères de son code postal) est géré par le visiteur affecté au département x (idDepartement)

-- Création de la vue mesPraticiens (id, nom, prenom, rue, codePostal, ville, email, telephone, idType, idSpecialite)
# Cette vue contient les praticiens résidant dans le même département que le visiteur
create or replace view mesPraticiens (id, nom, prenom, rue, codePostal, ville, email, telephone, idType, idSpecialite) as
    SELECT id, nom, prenom, rue, codePostal, ville, email, telephone, idType, idSpecialite
    FROM praticien
	where substring(codePostal, 1, 2) = (SELECT idDepartement from Levisiteur)
	order by nom, prenom;

# récupérer les villes (nom et code postal) situées dans le département géré par le visiteur connecté

-- Création de la vue mesVilles(nom, codePostal)
# Cette vue contient toutes les villes situées dans le département du visiteur

create or replace view mesVilles (nom, codePostal)  as
	SELECT nom, codePostal
	from ville
	where idDepartement = (select idDepartement from leVisiteur)
	order by nom;

# récupérer les visites du visiteur connecté
-- Création de la vue mesVisites (id, dateEtHeure,  idMotif, idVisiteur, idPraticien, bilan, premierMedicament, secondMedicament)
# Cette vue contient les visites réalisées par le visiteur

create or replace view mesVisites (id, dateEtHeure,  idMotif, idVisiteur, idPraticien, bilan, premierMedicament, secondMedicament) as
	SELECT id, dateEtHeure,  idMotif, idVisiteur, idPraticien, bilan, premierMedicament, secondMedicament
	from visite
	where idVisiteur = (select id from leVisiteur)
	order by dateEtHeure;

# récupérer les échantillons fournis lors des visites pour le visiteur connecté
--  Création de la vue mesEchantillons(idVisite, idMedicament, quantite)
# Cette vue contient les médicaments fournis en échantillons lors des visites du visiteur

create or replace view mesEchantillons(idVisite, idMedicament, quantite) as
	SELECT idVisite, idMedicament, quantite
	from echantillon
	where idVisite in  (select id from mesVisites);
