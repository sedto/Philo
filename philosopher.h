/* ************************************************************************** */
/*                                                                            */
/*                                                        :::      ::::::::   */
/*   philosopher.h                                      :+:      :+:    :+:   */
/*                                                    +:+ +:+         +:+     */
/*   By: dibsejra <dibsejra@student.42lausanne.c    +#+  +:+       +#+        */
/*                                                +#+#+#+#+#+   +#+           */
/*   Created: 2025/05/05 22:16:22 by dibsejra          #+#    #+#             */
/*   Updated: 2025/05/08 23:33:06 by dibsejra         ###   ########.fr       */
/*                                                                            */
/* ************************************************************************** */

#ifndef PHILOSOPHERS_H
# define PHILOSOPHERS_H
# include <pthread.h>
# include <time.h>
# include <sys/time.h>
# include <stdio.h>
# include <stdlib.h>
# include "42/libft/libft.h"
# include "42/printf/ft_printf.h"
# include "42/GNL/get_next_line.h"


typedef struct s_params
{
    int     		num;
    int     		time_to_die;
    int     		time_to_eat;
    int     		time_to_sleep;
    int     		meal_max;
	long			start_time;
	pthread_mutex_t	console_mutex;
	int				is_dead;
	pthread_t		m_is_dead;
	pthread_t		death_thread;
}	t_params;

typedef struct s_fork
{
	int				used;
	pthread_mutex_t	lock;
}	t_fork;

typedef struct s_phil
{
	pthread_t		thread;
	int				pos;
	long			last_meal;
	pthread_mutex_t	m_last_meal;
	int				meal_count;
	t_fork			*r_fork;
	int				r_taken;
	t_fork			*l_fork;
	int				l_taken;
	t_params		*params;
}	t_phil;
#endif