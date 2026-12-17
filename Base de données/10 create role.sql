use gsb;


-- création du rôle visiteurs
create role if not exists visiteurs;

-- attribution du droit select sur la table famille
grant select on famille to visiteurs;

-- attribution du droit select sur la table medicament
grant select on medicament to visiteurs;

-- attribution du droit select sur la table motif
grant select on motif to visiteurs;

-- attribution du droit select sur la table specialite
grant select on specialite to visiteurs;

-- attribution du droit select sur la table typePraticien 
grant select on typePraticien to visiteurs;

-- attribution du droit select sur la vue leVisiteur
grant select on leVisiteur to visiteurs;

-- attribution du droit select sur la vue mesVilles
grant select on mesvilles to visiteurs;

-- attribution du droit select sur la vue mesVisites
grant select on mesVisites to visiteurs;

-- attribution du droit select sur la vue mesPraticiens
grant select on mesPraticiens to visiteurs;

-- attribution du droit select sur la vue mesEchantillons
grant select on mesEchantillons to visiteurs;


-- attribution du droit d'exécution des procédures
grant execute on gsb.* to visiteurs;