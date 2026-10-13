LOGIN    = rozhang
DATA_DIR = /home/$(LOGIN)/data
COMPOSE  = docker compose -f srcs/docker-compose.yml

all: up

up: check dirs
	$(COMPOSE) up -d --build

check:
	@test -f srcs/.env || { echo "Missing srcs/.env (copy srcs/.env.example)"; exit 1; }
	@test -f secrets/db_password.txt || { echo "Missing secrets/db_password.txt"; exit 1; }
	@test -f secrets/db_root_password.txt || { echo "Missing secrets/db_root_password.txt"; exit 1; }
	@test -f secrets/wp_admin_password.txt || { echo "Missing secrets/wp_admin_password.txt"; exit 1; }
	@test -f secrets/wp_user_password.txt || { echo "Missing secrets/wp_user_password.txt"; exit 1; }

dirs:
	mkdir -p $(DATA_DIR)/mariadb $(DATA_DIR)/wordpress

down:
	$(COMPOSE) down

ps:
	$(COMPOSE) ps

logs:
	$(COMPOSE) logs -f

clean:
	$(COMPOSE) down --rmi all

fclean:
	$(COMPOSE) down -v --rmi all
	sudo rm -rf $(DATA_DIR)/mariadb $(DATA_DIR)/wordpress
	docker system prune -af

re: fclean all

.PHONY: all up check dirs down ps logs clean fclean re