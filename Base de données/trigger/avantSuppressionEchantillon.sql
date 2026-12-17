use gsb;

drop trigger if exists avantSuppressionEchantillon;

# Les échantillons ne sont pas supprimables, sauf par le compte root 


delimiter $$

-- Création du trigger avantSuppressionEchantillon
create trigger avantSuppressionEchantillon
    before delete
    on Echantillon
    for each row
begin
    if user() != 'root@localhost' then
         SIGNAL sqlstate '45000' set message_text = 'La suppression n''est pas autorisée';
    end if;
end;

$$