from flask import render_template, redirect, url_for, flash, request
from flask_login import login_user, logout_user, current_user
from app.auth import bp


@bp.route('/login', methods=['GET', 'POST'])
def login():
    """User login route."""
    if current_user.is_authenticated:
        return redirect(url_for('main.index'))

    if request.method == 'POST':
        # TODO: Implement login logic
        flash('Login functionality not yet implemented', 'info')
        return redirect(url_for('main.index'))

    return render_template('auth/login.html', title='Sign In')


@bp.route('/logout')
def logout():
    """User logout route."""
    logout_user()
    return redirect(url_for('main.index'))


@bp.route('/register', methods=['GET', 'POST'])
def register():
    """User registration route."""
    if current_user.is_authenticated:
        return redirect(url_for('main.index'))

    if request.method == 'POST':
        # TODO: Implement registration logic
        flash('Registration functionality not yet implemented', 'info')
        return redirect(url_for('auth.login'))

    return render_template('auth/register.html', title='Register')