-- Suppression de la vite de test 99
delete from visite where id = 99;

-- Test 01 : Vérification que toutes les visites d'un visiteur concernen les praticien de ce visiteur
select if(
    exists (
        select 1
        from visite
        join visiteur on visite.idVisiteur = visiteur.id
        join praticien on visite.idPraticien = praticien.id
        where substring(praticien.codePostal, 1, 2) != visiteur.idDepartement
    ),
    'Erreur',
    'OK'
) as statut;

-- Test 02 Tentative d'insertion d'une visite avec un praticien d'un autre département
insert into visite (id, dateEtHeure, idMotif, idVisiteur, idPraticien) values
    (99, current_date + interval 20 hour, 1, 'a17', 25);


-- Test 03 Vérification de l'absence de visite programmée à plus de 2 mois
select if(
    exists (
        select 1
		From visite
		where dateEtHeure > now() + interval 2 month
	),
    'Erreur',
    'OK'
) as statut;

-- Test 04 Tentative d'insertion d'une visite programmée au dela de 2 mois

insert into visite (id, dateEtHeure, idMotif, idVisiteur, idPraticien) values
    (99, now() + interval 2 month + interval 1 minute, 1, 'a17', 25);


-- Test 05  Vérification de l'absence de visite le dimanche
select if(
    exists (
		Select 1
		From visite
		where weekday(dateEtHeure) = 6
	),
    'Erreur',
    'OK'
) as statut;		

-- Test 06 Tentative d'insertion d'une visite le dimanche

set @prochainDimanche = curdate() + interval (7 - weekday(curdate()) + 6) % 7 day;
insert into visite (id, dateEtHeure, idMotif, idVisiteur, idPraticien) values
    (99, @prochainDimanche + interval 9 hour, 1, 'a17', 25);



-- Test 07 Vérification de l'absence de visite hors de la période 8h - 19h
select if(
    exists (
		Select 1
		From visite
		where time(dateEtHeure) not between time('08:00:00') and time('19:00:00')
	),
    'Erreur',
    'OK'
) as statut;	

-- Test 08 Tentatice d'insertion d'une visite en dehors des horaires
insert into visite (id, dateEtHeure, idMotif, idVisiteur, idPraticien) values
    (99, current_date + interval 20 hour, 1, 'a17', 1);


-- Test 09 : Vérification de la présence d'une seule visite programmée par praticien
select if(
    exists (
		Select idPraticien, count(*)
		From visite
		where bilan is null
		group by idPraticien
		having count(*) > 1
	),
    'Erreur',
    'OK'
) as statut;	

-- Test 10 : Tentative d'insertion d'une seconde visite programmée chez un praticien

insert into visite (id, dateEtHeure, idMotif, idVisiteur, idPraticien) values
    (99, current_date + interval 7 day, 1, 'a17', 3);


-- Test 11 : Vérification de la cohérence des visites sans bilan : premierMedicament et secondMedicament non renseignés et aucun échantillon
select if(
    exists (
		Select id
		from visite
		where bilan is null
		  and ((premierMedicament is not null or secondMedicament is not null)
				   or (id in (select idVisite from echantillon)))),
    'Erreur',
    'OK'
) as statut;	


-- Test 12 : Tentative d'insertion d'une visite sans bilan mais avec un médicament renseigné le premier
insert into visite (id, dateEtHeure, idMotif, idVisiteur, idPraticien, premierMedicament) values
    (99, current_date + interval 7 day, 1, 'a17', 3, 'AMOXIG12');


-- Test 13 : Tentative d'insertion d'une visite sans bilan mais avec le second médicament renseigné le premier
insert into visite (id, dateEtHeure, idMotif, idVisiteur, idPraticien, secondMedicament) values
    (99, current_date + interval 7 day, 1, 'a17', 3, 'AMOXIG12');



-- Test 14 : Tentative d'insertion d'une visite sans bilan mais avec un échantillon
insert into visite (id, dateEtHeure, idMotif, idVisiteur, idPraticien) values
    (99, curdate() + interval 8 day + interval 10 hour, 1, 'a17', 3);

insert into echantillon(idVisite, idMedicament, quantite) values
    (99,'AMOXIG12',2);

delete from visite where id >= 99;

-- Test 15 : Vérification de l'absence de visite avec bilan, mais sans premierMedicament
select if(
    exists (
		Select 1
		from visite
		where bilan is not null
		and premierMedicament is null),
    'Erreur',
    'OK'
) as statut;	


-- Test 16 : Tentative d'insertion d'une visite avec bilan mais sans le premier médicament renseigné
insert into visite (id, dateEtHeure, idMotif, bilan, idVisiteur, idPraticien, secondMedicament) values
    (99, current_date + interval 7 day, 1, 'Super !', 'a17', 3, 'AMOXIG12');



-- Test 17 : Vérification de l'absence d'un visite contenant plus de 10 médicaments en échantillon
select if(
    exists (
		Select idVisite
		from echantillon
		group by idVisite
		having count(*) > 10),
    'Erreur',
    'OK'
) as statut;	

-- Test 18 : Tentative d'insertion d'un visite avec plus de 10 médicaments en échantillon
insert into visite (id, dateEtHeure, idMotif, bilan, idVisiteur, idPraticien, premierMedicament) values
    (99, current_date + interval 7 day, 1, 'Super !', 'a17', 3, 'AMOXIG12');

insert into echantillon(idVisite, idMedicament, quantite) values
    (99,'AMOXIG12',2),
    (99,'APATOUX22',5),
    (99,'BACTIV13',3),
    (99,'BITALV',2),
    (99,'DOLRIL7',2),
    (99,'EQUILARX6',2),
    (99,'INSXT5',2),
    (99,'PARMOL16',2),
    (99,'PIRIZ8',2),
    (99,'TROXT21',2),
    (99,'URIEG6',2);



# Moins de deux heures entre 2 visites d'un même visiteur
# il faut trouver le moyen de faire le lien entre une visite et la visite précédente du même visiteur pour pouvoir calculer l'écart entre les deux visites
# la fonction de fenêtrage LAG permet de faire le lien entre une ligne et la ligne précédente d'un même groupe
# on partitionne par idVisiteur pour faire le lien entre les visites d'un même visiteur et on ordonne par dateEtHeure pour faire le lien entre une visite et la visite précédente
# la fonction LAG(dateEtHeure) va permettre de récupérer la date de la visite précédente pour chaque visite
# on peut ensuite faire une requête sur cette requête pour ne garder que les visites pour lesquelles la visite précédente existe (visite_precedente is not null) et pour lesquelles l'écart entre la visite et la visite précédente est inférieur à 120 minutes

-- Select id, idVisiteur, dateEtHeure,
--       LAG(dateEtHeure) OVER (PARTITION BY idVisiteur ORDER BY dateEtHeure) AS visite_precedente
-- From visite;

select if(
    exists (
		select id from (
						  select id,
								 dateEtHeure,
								 lag(dateEtHeure) over (partition by idvisiteur order by dateEtHeure) as visite_precedente
						  from visite
					  ) t
		where visite_precedente is not null
		  and timestampdiff(minute, visite_precedente, dateetheure) < 120),
      'Erreur',
    'OK'
) as statut;	

  
  

-- Test 20 : Tentative d'insertion de 2 visites programmées à moins de 2 heures d'une visite précédente pour le même visiteur
delete from visite where id = 99;

insert into visite (id, dateEtHeure, idMotif, idVisiteur, idPraticien) values
    (99, current_date + interval 8 day + interval 8 hour, 1, 'a17', 3);

insert into visite (id, dateEtHeure, idMotif, idVisiteur, idPraticien) values
    (100, current_date + interval 8 day + interval 9 hour + interval 59 minute , 1, 'a17', 3);

select * from visite where id >= 99;

