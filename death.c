/* ************************************************************************** */
/*                                                                            */
/*                                                        :::      ::::::::   */
/*   death.c                                            :+:      :+:    :+:   */
/*                                                    +:+ +:+         +:+     */
/*   By: dibsejra <dibsejra@student.42lausanne.c    +#+  +:+       +#+        */
/*                                                +#+#+#+#+#+   +#+           */
/*   Created: 2025/05/08 23:32:06 by dibsejra          #+#    #+#             */
/*   Updated: 2025/05/08 23:33:02 by dibsejra         ###   ########.fr       */
/*                                                                            */
/* ************************************************************************** */

#include "philosopher.h"

int	check_philo_death(t_phil *phil, long cur_time)
{
	int	dead;
	int	last_meal;

	dead = 0;
	pthread_mutex_lock(&(phil->m_last_meal));
	last_meal = cur_time - phil->last_meal;
	pthread_mutex_unlock(&(phil->m_last_meal));
	if (last_meal > phil->params->time_to_die)
	{
		pthread_mutex_lock(&(phil->params->console_mutex));
		pthread_mutex_lock(&(phil->params->m_is_dead));
		phil->params->is_dead = 1;
		pthread_mutex_unlock(&(phil->params->m_is_dead));
		printf("%09ld %d died\n", cur_time, phil->pos);
		pthread_mutex_unlock(&(phil->params->console_mutex));
		dead = 1;
	}
	return (dead);
}
