set SQL_SAFE_UPDATES=0;
set FOREIGN_KEY_CHECKS=0;

use hw_4;

alter table actor add constraint pk_actor primary key (actor_id);

alter table address 
add constraint pk_address primary key (address_id),
add constraint fk_address_city foreign key (city_id) references city(city_id);

alter table category 
add constraint pk_category primary key (category_id);

alter table city 
add constraint pk_city primary key (city_id),
add constraint fk_city_country foreign key (country_id) references country(country_id);

alter table country 
add constraint pk_country primary key (country_id);

alter table customer 
add constraint pk_customer primary key (customer_id),
add constraint fk_customer_store foreign key (store_id) references store(store_id),
add constraint fk_customer_address foreign key (address_id) references address(address_id);

alter table film 
add constraint pk_film primary key (film_id),
add constraint fk_film_language foreign key (language_id) references language(language_id);

alter table film_actor 
add constraint pk_film_actor primary key (actor_id, film_id),
add constraint fk_film_actor_actor foreign key (actor_id) references actor(actor_id),
add constraint fk_film_actor_film foreign key (film_id) references film(film_id);

alter table film_category 
add constraint pk_film_category primary key (film_id, category_id),
add constraint fk_film_category_film foreign key (film_id) references film(film_id),
add constraint fk_film_category_category foreign key (category_id) references category(category_id);

alter table inventory 
add constraint pk_inventory primary key (inventory_id),
add constraint fk_inventory_film foreign key (film_id) references film(film_id),
add constraint fk_inventory_store foreign key (store_id) references store(store_id);

alter table language 
add constraint pk_language primary key (language_id);

alter table payment 
add constraint pk_payment primary key (payment_id),
add constraint fk_payment_customer foreign key (customer_id) references customer(customer_id),
add constraint fk_payment_staff foreign key (staff_id) references staff(staff_id),
add constraint fk_payment_rental foreign key (rental_id) references rental(rental_id);

alter table rental 
add constraint pk_rental primary key (rental_id),
add constraint fk_rental_inventory foreign key (inventory_id) references inventory(inventory_id),
add constraint fk_rental_customer foreign key (customer_id) references customer(customer_id),
add constraint fk_rental_staff foreign key (staff_id) references staff(staff_id),
modify column rental_date datetime,
add constraint u_rental_date unique (rental_date, inventory_id, customer_id);

alter table staff 
add constraint pk_staff primary key (staff_id),
add constraint fk_staff_address foreign key (address_id) references address(address_id),
add constraint fk_staff_store foreign key (store_id) references store(store_id);

alter table store 
add constraint pk_store primary key (store_id),
add constraint fk_store_address foreign key (address_id) references address(address_id);

-- Query 1: What is the average length of films in each category? List the results in alphabetic order of categories. --
select category.name, round(avg(film.length), 2) as avg_length			
from film join film_category fc on film.film_id = fc.film_id			-- join tables to associate each film with its category
		  join category on fc.category_id = category.category_id
group by category.name													-- group by category name for calculation of average film length
order by category.name;													-- sort categories alphabetically

-- Query 2: Which categories have the longest and shortest average film lengths? -- 
with avg_lengths as (
    select category.name as category, avg(film.length) as avg_length
    from film join film_category fc on film.film_id = fc.film_id			-- join tables to associate film with their categories 
			  join category on fc.category_id = category.category_id
    group by category.name													-- group by category for finding average film length per category
)
select 'Longest Average' as description, category, round(avg_length, 2) as avg_length		-- select the category with the greatest average length movies
from avg_lengths
where avg_length = (select max(avg_length) from avg_lengths)				
union																						-- combine select results
select 'Shortest Average', category, round(avg_length, 2)									-- select the category with the greatest average length movies
from avg_lengths
where avg_length = (select min(avg_length) from avg_lengths);

-- Query 3: Which customers have rented action but not comedy or classic movies? --
select customer.customer_id, customer.first_name, customer.last_name
from customer join rental on customer.customer_id = rental.customer_id					-- join tables to find which customers rented which categories
			  join inventory on rental.inventory_id = inventory.inventory_id
			  join film on inventory.film_id = film.film_id
			  join film_category fc on film.film_id = fc.film_id
			  join category on fc.category_id = category.category_id
group by customer.customer_id, customer.first_name, customer.last_name
having 
    sum(category.name = 'Action') > 0          -- make sure there is at least one Action film
    and sum(category.name = 'Comedy') = 0      -- make sure there are no Comedy films
    and sum(category.name = 'Classics') = 0;   -- make sure there are no Classics films

-- Query 4: Which actor has appeared in the most English-language movies? --
select actor.actor_id, actor.first_name, actor.last_name, count(film.film_id) as english_films
from actor join film_actor fa on actor.actor_id = fa.actor_id			-- join tables to sort actors by movies of diffent languages
		   join film on fa.film_id = film.film_id
		   join language on film.language_id = language.language_id
where language.name = 'English'											-- filter only English language movies
group by actor.actor_id, actor.first_name, actor.last_name
order by english_films desc
limit 1;															-- order by descending and limit to 1 to make sure only the most frequent actor is shown

-- Query 5: How many distinct movies were rented for exactly 10 days from the store where Mike works? --
select count(distinct inventory.film_id) as films_rented_10_days
from rental join inventory on rental.inventory_id = inventory.inventory_id			-- join tables to get which stores sell what and who works there
			join store on inventory.store_id = store.store_id
			join staff on store.store_id = staff.store_id
where staff.first_name = 'Mike' and datediff(rental.return_date, rental.rental_date) = 10;		-- filter the staff for Mike find the rental date difference of 10 days

-- Query 6: Alphabetically list actors who appeared in the movie with the largest cast of actors. --
with film_cast_counts as (										-- get total number of actors for each film
    select fa.film_id, count(fa.actor_id) as num_actors
    from film_actor fa
    group by fa.film_id
),
max_cast as (													-- find the film with the largest cast
    select film_id
    from film_cast_counts
    where num_actors = (select max(num_actors) from film_cast_counts)
)
select actor.first_name, actor.last_name 
from actor join film_actor fa on actor.actor_id = fa.actor_id	-- join the tables and max_cast sort actors by film and then show only the result of the largest cast
		   join max_cast mc on fa.film_id = mc.film_id
order by actor.last_name, actor.first_name;						-- order actors alphabetically