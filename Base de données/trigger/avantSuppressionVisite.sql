use gsb;

drop trigger if exists avantSuppressionVisite;

delimiter $$

# Ce déclencheur vérifie les données avant la suppression d'une visite dans la table Visite
# Il vérifie que :
#         la visite appartient au visiteur connecté
#         la visite n'est pas clôturée (bilan renseigné)
#        un visiteur ne peut supprimer que ses propres visites, sauf le compte root qui peut supprimer n'importe quelle visite

-- Création du trigger avantSuppressionVisite
create trigger avantSuppressionVisite
    before delete
    on Visite
    for each row
begin
    if user() != 'root@localhost' then
        # vérification de l'identifiant de la visite qui doit faire partie des visites du visiteur connecté
        if not exists(select 1 from mesVisites where id = old.id) then
            SIGNAL sqlstate '45000' set message_text = 'Cette visite ne vous concerne pas';
        end if;
        #
        if old.bilan is not null then
            SIGNAL sqlstate '45000' set message_text = 'Une visite clôturée ne peut être supprimée ';
        end if;
    end if;
end;

$$