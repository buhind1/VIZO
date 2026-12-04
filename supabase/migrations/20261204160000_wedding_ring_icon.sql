-- Weddings category uses the ring icon (drawn by the app).
update public.categories
set icon = 'ring'
where slug = 'weddings';
