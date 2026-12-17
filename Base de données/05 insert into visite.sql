-- Création d'un jeu d'essai pour les visites des visiteurs a17 (somme) et a18 (corse)
# Ce script doit être lancé par l'utilisateur root

set SQL_SAFE_UPDATES = 0;

use gsb;

-- Suppression préalable des échantillons puis des visites
delete from echantillon;
delete from visite;

-- Réinitialisation de l'auto_increment sur la table visite
alter table visite auto_increment = 1;

# Récupération du lundi précédent
set @lundi = current_date()
    - interval weekday(current_date) day
    - interval 7 day;

-- Création de 6 visites concernant la semaine précédente

insert into visite (dateEtHeure, idMotif, idVisiteur, idPraticien)
values (@lundi + interval 15 hour, 1, 'a17', 1);

insert into visite (dateEtHeure, idMotif, idVisiteur, idPraticien)
values (@lundi + interval 17 hour, 1, 'a17', 2);

insert into visite (dateEtHeure, idMotif, idVisiteur, idPraticien)
values (@lundi + interval 1 day + interval 9 hour + interval 30 minute, 2, 'a17', 3);

insert into visite (dateEtHeure, idMotif, idVisiteur, idPraticien)
values (@lundi + interval 1 day + interval 11 hour + interval 30 minute, 1, 'a17', 4);

insert into visite (dateEtHeure, idMotif, idVisiteur, idPraticien)
values (@lundi + interval 12 hour, 1, 'a18', 121);

insert into visite (dateEtHeure, idMotif, idVisiteur, idPraticien)
values (@lundi + interval 17 hour, 1, 'a18', 122);

-- Création de 5 visites concernant la semaine courante

insert into visite (dateEtHeure, idMotif, idVisiteur, idPraticien)
values (@lundi + interval 7 day + interval 14 hour, 3, 'a17', 5);

insert into visite (dateEtHeure, idMotif, idVisiteur, idPraticien)
values (@lundi + interval 7 day + interval 17 hour, 4, 'a17', 6);

insert into visite (dateEtHeure, idMotif, idVisiteur, idPraticien)
values (@lundi + interval 8 day + interval 10 hour, 5, 'a17', 7);

insert into visite (dateEtHeure, idMotif, idVisiteur, idPraticien)
values (@lundi + interval 9 day + interval 10 hour, 1, 'a17', 8);

insert into visite (dateEtHeure, idMotif, idVisiteur, idPraticien)
values (@lundi + interval 10 day + interval 10 hour, 1, 'a17', 9);

-- Création de 10 visites concernant la semaine prochaine

insert into visite (dateEtHeure, idMotif, idVisiteur, idPraticien)
values (@lundi + interval 14 day + interval 15 hour, 1, 'a17', 101);

insert into visite (dateEtHeure, idMotif, idVisiteur, idPraticien)
values (@lundi + interval 14 day + interval 17 hour, 1, 'a17', 102);

insert into visite (dateEtHeure, idMotif, idVisiteur, idPraticien)
values (@lundi + interval 15 day + interval 10 hour + interval 30 minute, 2, 'a17', 103);

insert into visite (dateEtHeure, idMotif, idVisiteur, idPraticien)
values (@lundi + interval 15 day + interval 13 hour, 1, 'a17', 104);

insert into visite (dateEtHeure, idMotif, idVisiteur, idPraticien)
values (@lundi + interval 16 day + interval 15 hour, 3, 'a17', 105);

insert into visite (dateEtHeure, idMotif, idVisiteur, idPraticien)
values (@lundi + interval 16 day + interval 17 hour, 4, 'a17', 106);

insert into visite (dateEtHeure, idMotif, idVisiteur, idPraticien)
values (@lundi + interval 17 day + interval 10 hour, 5, 'a17', 107);

insert into visite (dateEtHeure, idMotif, idVisiteur, idPraticien)
values (@lundi + interval 17 day + interval 14 hour, 1, 'a17', 108);

insert into visite (dateEtHeure, idMotif, idVisiteur, idPraticien)
values (@lundi + interval 18 day + interval 9 hour + interval 30 minute, 2, 'a17', 109);

insert into visite (dateEtHeure, idMotif, idVisiteur, idPraticien)
values (@lundi + interval 18 day + interval 9 hour + interval 30 minute, 2, 'a18', 123);

-- Mise à jour du bilan, des médicaments présentés et des échantillons fournis pour les 2 premières visites

update visite
set bilan = 'Présentation satisfaisante',
    premierMedicament = '3MYC7'
where id = 1;

update visite
set bilan = 'Présentation difficile',
    premierMedicament = 'JOVAI8',
    secondMedicament = 'AMOXIG12'
where id = 2;


insert into echantillon (idVisite, idMedicament, quantite)
values (1, 'AMOXIG12', 2);

insert into echantillon (idVisite, idMedicament, quantite)
values (1, 'APATOUX22', 5);

insert into echantillon (idVisite, idMedicament, quantite)
values (2, 'BACTIG10', 6);

insert into echantillon (idVisite, idMedicament, quantite)
values (2, 'AMOXIG12', 3);

insert into echantillon (idVisite, idMedicament, quantite)
values (2, 'BACTIV13', 3);

