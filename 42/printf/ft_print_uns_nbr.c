/* ************************************************************************** */
/*                                                                            */
/*                                                        :::      ::::::::   */
/*   ft_print_uns_nbr.c                                 :+:      :+:    :+:   */
/*                                                    +:+ +:+         +:+     */
/*   By: dibsejra <dibsejra@student.42lausanne.c    +#+  +:+       +#+        */
/*                                                +#+#+#+#+#+   +#+           */
/*   Created: 2024/10/19 17:40:27 by dibsejra          #+#    #+#             */
/*   Updated: 2024/10/19 20:27:37 by dibsejra         ###   ########.fr       */
/*                                                                            */
/* ************************************************************************** */

#include "ft_printf.h"

int	ft_print_uns_nbr(unsigned int nb)
{
	int	count;

	count = 0;
	if (nb >= 10)
	{
		count = count + ft_print_uns_nbr(nb / 10);
	}
	ft_putchar((nb % 10) + '0');
	count++;
	return (count);
}
