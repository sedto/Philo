/* ************************************************************************** */
/*                                                                            */
/*                                                        :::      ::::::::   */
/*   init.c                                             :+:      :+:    :+:   */
/*                                                    +:+ +:+         +:+     */
/*   By: dibsejra <dibsejra@student.42lausanne.c    +#+  +:+       +#+        */
/*                                                +#+#+#+#+#+   +#+           */
/*   Created: 2025/05/05 23:18:56 by dibsejra          #+#    #+#             */
/*   Updated: 2025/05/05 23:39:18 by dibsejra         ###   ########.fr       */
/*                                                                            */
/* ************************************************************************** */

#include "philosopher.h"

int init_params(t_params *params, int argc, char **argv)
{
    if (argc < 5)
    {
        ft_printf("Usage : ./philo number_philos time_die");
        ft_printf("time_eat time_sleep [number_eat]\n");
        return (0);
    }
    params->num = ft_atoi(argv[1]);
    params->time_to_die = ft_atoi(argv[2]);
    params->time_to_eat = ft_atoi(argv[3]);
    params->time_to_sleep = ft_atoi(argv[4]);
    params->meal_max = -1;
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
	pthread_mutex_init(&(params->is_dead), NULL);
	return (1);
}