# **************************************************************************** #
#                                                                              #
#                                                         :::      ::::::::    #
#    Makefile                                           :+:      :+:    :+:    #
#                                                     +:+ +:+         +:+      #
#    By: dibsejra <dibsejra@student.42lausanne.c    +#+  +:+       +#+         #
#                                                 +#+#+#+#+#+   +#+            #
#    Created: 2025/05/10 16:27:07 by dibsejra          #+#    #+#              #
#    Updated: 2025/05/10 16:27:08 by dibsejra         ###   ########.fr        #
#                                                                              #
# **************************************************************************** #


NAME        = philo
# Compilateur et flags
CC          = cc
CFLAGS      = -Wall -Wextra -Werror -pthread
RM          = rm -f
# Dossier pour les objets
OBJ_DIR     = obj
# Codes couleur
GREEN       = \033[32m
RED         = \033[31m
YELLOW      = \033[33m
BLUE        = \033[34m
RESET       = \033[0m
# Fichiers sources
SRCS        = main.c \
              utils.c \
              init.c \
              death.c \
              forks.c \
              threads.c

# Fichiers headers
HEADERS     = philosopher.h
# Fichiers objets
OBJS        = $(patsubst %.c,$(OBJ_DIR)/%.o,$(SRCS))
# Headers
INCLUDES    = -I.

# Règles
all: $(OBJ_DIR) $(NAME)

# Création du dossier obj
$(OBJ_DIR):
	@mkdir -p $(OBJ_DIR)

# Règle de compilation pour les objets
$(OBJ_DIR)/%.o: %.c $(HEADERS) | $(OBJ_DIR)
	@$(CC) $(CFLAGS) $(INCLUDES) -c $< -o $@
	@printf "$(GREEN)Compilation: $<$(RESET)\n"

# Compilation du programme principal
$(NAME): $(OBJS)
	@printf "$(YELLOW)[Édition des liens...]$(RESET)\n"
	@$(CC) $(CFLAGS) $(OBJS) -o $(NAME)
	@printf "$(GREEN)[Programme $(NAME) créé avec succès]$(RESET)\n"

clean:
	@printf "$(RED)[Suppression des objets]$(RESET)\n"
	@$(RM) -r $(OBJ_DIR)

fclean: clean
	@printf "$(RED)[Suppression de $(NAME)]$(RESET)\n"
	@$(RM) $(NAME)
	@printf "$(RED)[Tout a été nettoyé]$(RESET)\n"

re: fclean all

.PHONY: all clean fclean re