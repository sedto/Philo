# **************************************************************************** #
#                                                                              #
#                                                         :::      ::::::::    #
#    Makefile                                           :+:      :+:    :+:    #
#                                                     +:+ +:+         +:+      #
#    By: dibsejra <dibsejra@student.42lausanne.c    +#+  +:+       +#+         #
#                                                 +#+#+#+#+#+   +#+            #
#    Created: 2024/10/17 17:35:32 by dibsejra          #+#    #+#              #
#    Updated: 2024/10/19 19:35:42 by dibsejra         ###   ########.fr        #
#                                                                              #
# **************************************************************************** #


CC = gcc
CFLAGS = -Wall -Wextra -Werror
RM = rm -f

NAME = libftprintf.a

SRCS = ft_printf.c ft_print_carac.c ft_print_hex.c ft_print_nbr.c ft_print_ptr.c ft_print_str.c \
	ft_print_uns_nbr.c \

OBJS = $(SRCS:.c=.o)

all: $(NAME)

$(NAME): $(OBJS)
	ar	rcs $(NAME) $(OBJS)

clean:
	$(RM) $(OBJS)

fclean:	clean
	$(RM) $(NAME)

re: fclean all

%.o: %.c ft_printf.h
	$(CC) $(CFLAGS) -c $< -o$@