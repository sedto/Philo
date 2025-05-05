/* ************************************************************************** */
/*                                                                            */
/*                                                        :::      ::::::::   */
/*   ft_printf.h                                        :+:      :+:    :+:   */
/*                                                    +:+ +:+         +:+     */
/*   By: dibsejra <dibsejra@student.42lausanne.c    +#+  +:+       +#+        */
/*                                                +#+#+#+#+#+   +#+           */
/*   Created: 2024/10/17 17:01:52 by dibsejra          #+#    #+#             */
/*   Updated: 2024/10/19 20:30:49 by dibsejra         ###   ########.fr       */
/*                                                                            */
/* ************************************************************************** */

#ifndef FT_PRINTF_H
# define FT_PRINTF_H

# include <stdarg.h>
# include <unistd.h>

int		ft_printf(const char *format, ...);
int		ft_print_str(char *str);
int		ft_print_nbr(int nb);
int		ft_print_carac(char c);
int		ft_print_hex(unsigned int nbr, char format);
int		ft_print_ptr(void *ptr);
int		ft_print_uns_nbr(unsigned int nb);
void	ft_putchar(char c);

#endif