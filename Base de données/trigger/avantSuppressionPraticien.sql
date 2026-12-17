use gsb;

drop trigger if exists avantSuppressionPraticien;

# Ce déclencheur vérifie les données avant la suppression d'un praticien dans la table Praticien
# Il vérifie que :
#         le praticien appartient au visiteur connecté
#         le praticien n'est pas lié à une visite


delimiter $$

-- Création du trigger avantSuppressionPraticien
create trigger avantSuppressionPraticien
    before delete
    on Praticien
    for each row
begin
    # Le praticien doit faire partie des praticiens du visiteur connecté
    if not exists (select 1 from mesPraticiens where id = old.id) then
        SIGNAL sqlstate '45000' set message_text = 'Le praticien n''est pas dans le secteur du visiteur';
    end if;

    # Le praticien ne doit pas être lié à une visite
    if exists (select 1 from mesVisites where idPraticien = old.id) then
        SIGNAL sqlstate '45000' set message_text = 'Ce praticien ne peut pas être supprimé';
    end if;

end

$$