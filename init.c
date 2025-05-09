/* ************************************************************************** */
/*                                                                            */
/*                                                        :::      ::::::::   */
/*   init.c                                             :+:      :+:    :+:   */
/*                                                    +:+ +:+         +:+     */
/*   By: dibsejra <dibsejra@student.42lausanne.c    +#+  +:+       +#+        */
/*                                                +#+#+#+#+#+   +#+           */
/*   Created: 2025/05/05 23:18:56 by dibsejra          #+#    #+#             */
/*   Updated: 2025/05/09 16:04:22 by dibsejra         ###   ########.fr       */
/*                                                                            */
/* ************************************************************************** */

#include "philosopher.h"

void init_philo(t_phil *phil, t_fork **forks, t_params *params, int i)
{
	phil->params = params;
	phil->pos = i;
	phil->last_meal = 0;
	phil->meal_count = 0;
	phil->r_fork = &((*forks)[i]);
	phil->r_taken = 0;
	phil->l_taken = 0;
	if (i == params->num - 1)
		phil->l_fork = &((*forks)[0]);
	else
		phil->l_fork = &((*forks)[i + 1]);
	phil->l_fork->used = 0;
	pthread_mutex_init(&(phil->m_last_meal), NULL);
	pthread_mutex_init(&(phil->l_fork->lock), NULL);
}

int create_philos(t_phil **philos, t_fork **forks, t_params *params)
{
	int i;

	*philos = malloc(sizeof(t_phil) * params->num);
	if (!*philos)
		return (0);
	*forks = malloc(sizeof(t_fork) * params->num);
	if (!*fork)
	{
		free(*philos);
		return (0);
	}
	i = 0;
	while (i < params->num)
	{
		init_philo(&(*philos)[i], forks, params, i);
		i++;
	}
	return (1);
}

int init_params(t_params *params, int argc, char **argv)
{
    if (argc < 5)
    {
        printf("Usage : ./philo number_philos time_die");
        printf("time_eat time_sleep [number_eat]\n");
        return (0);
    }
    params->num = ft_atoi(argv[1]);
    params->time_to_die = ft_atoi(argv[2]);
    params->time_to_eat = ft_atoi(argv[3]);
    params->time_to_sleep = ft_atoi(argv[4]);
    params->meal_max = -1;
	// -1 mean no limit or no value
    if (argc > 5)
    {
        params->meal_max = ft_atoi(argv[5]);
        if(ft_atoi(argv[5]) < 0)
            return (0);
    }
    params->is_dead = 0;
    if (params->num <= 0 || params->time_to_die < 0 || params->time_to_eat < 0
        || params->time_to_sleep < 0)
        	return (0);
	pthread_mutex_init(&(params->console_mutex), NULL);
	pthread_mutex_init(&(params->m_is_dead), NULL);
	return (1);
}