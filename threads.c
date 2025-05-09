/* ************************************************************************** */
/*                                                                            */
/*                                                        :::      ::::::::   */
/*   threads.c                                          :+:      :+:    :+:   */
/*                                                    +:+ +:+         +:+     */
/*   By: dibsejra <dibsejra@student.42lausanne.c    +#+  +:+       +#+        */
/*                                                +#+#+#+#+#+   +#+           */
/*   Created: 2025/05/07 14:25:25 by dibsejra          #+#    #+#             */
/*   Updated: 2025/05/09 17:10:16 by dibsejra         ###   ########.fr       */
/*                                                                            */
/* ************************************************************************** */

#include "philosopher.h"

int create_threads(t_phil **philos, t_params *params)
{
	int	i;

	params->start_time = get_timestamp();
	i =0;
	while (i < params->num)
	{
		if (pthread_create(&((*philos)[i].thread), NULL,
			philo_life, &((*philos)[i])))
			return (0);
			i++;
	}
	if (pthread_create(&(params->death_thread), NULL,
        check_philos_death, philos))
		return (0);
	return (1);
}
int	wait_threads(t_phil **philos, t_params *params)
{
	int	cur;
	int	return_code;

	cur = 0;
	return_code = 1;
	while (cur < params->num)
	{
		if (pthread_join((*philos)[cur].thread, NULL))
			return_code = 0;
		cur++;
	}
	return (return_code);
}
int	stop_threads(t_phil *phil)
{
	pthread_mutex_lock(&(phil->params->m_is_dead));
	phil->params->is_dead = 1;
	pthread_mutex_unlock(&(phil->params->m_is_dead));
	return (EXIT_FAILURE);
}
void *philo_life(void *arg)
{
    t_phil *phil;

    phil = (t_phil *)arg;
    if (phil->pos % 2 != 0)
        ft_usleep(phil->params->time_to_eat);    
    while (!is_dead(phil) && (phil->meal_count < phil->params->meal_max 
           || phil->params->meal_max <= 0))
    {
        take_fork('l', phil);
        if (phil->l_taken)
            take_fork('r', phil);
        if (phil->r_taken && phil->l_taken)
        {
            write_state("is eating", phil);
            ft_usleep(phil->params->time_to_eat);
            phil->meal_count++;
            pthread_mutex_lock(&(phil->m_last_meal));
            phil->last_meal = get_timestamp() - phil->params->start_time;
            pthread_mutex_unlock(&(phil->m_last_meal));
            release_forks_and_sleep(phil);
        }
    }
    return (NULL);
}