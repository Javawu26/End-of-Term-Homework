package com.gradeflow.web;

import com.gradeflow.model.Student;
import com.gradeflow.model.User;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

import java.io.IOException;

@WebServlet(name = "ProfileServlet", urlPatterns = "/profile")
public class ProfileServlet extends BaseServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        User user = currentUser(request);
        if (user == null) {
            redirect(request, response, "/login");
            return;
        }
        prepare(request, user);
        render(request, response, "profile");
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        User user = currentUser(request);
        if (user == null) {
            redirect(request, response, "/login");
            return;
        }

        String action = param(request, "action");
        if (!"password".equals(action)) {
            request.setAttribute("passwordError", "无法识别的操作。");
            prepare(request, user);
            render(request, response, "profile");
            return;
        }

        String currentPassword = request.getParameter("currentPassword");
        String newPassword = request.getParameter("newPassword");
        String confirmPassword = request.getParameter("confirmPassword");
        String error = null;

        if (currentPassword == null || currentPassword.isEmpty()
                || newPassword == null || newPassword.isEmpty()
                || confirmPassword == null || confirmPassword.isEmpty()) {
            error = "请完整填写当前密码与新密码。";
        } else if (newPassword.length() < 6 || newPassword.length() > 64) {
            error = "新密码长度需在 6–64 个字符之间。";
        } else if (!newPassword.equals(confirmPassword)) {
            error = "两次输入的新密码不一致。";
        } else if (newPassword.equals(currentPassword)) {
            error = "新密码不能与当前密码相同。";
        }

        if (error == null) {
            boolean changed = store.changePassword(user.getUsername(), currentPassword, newPassword);
            if (!changed) {
                error = "当前密码不正确，请重新输入。";
            } else {
                User refreshed = store.getUser(user.getUsername());
                if (refreshed != null) {
                    HttpSession session = request.getSession(true);
                    session.setAttribute("currentUser", refreshed);
                }
                flash(request, "success", "登录密码已更新，请牢记新密码。");
                redirect(request, response, "/profile");
                return;
            }
        }

        request.setAttribute("passwordError", error);
        prepare(request, user);
        render(request, response, "profile");
    }

    private void prepare(HttpServletRequest request, User user) {
        request.setAttribute("user", user);
        if (user.isStudent()) {
            Student student = store.getStudentForUser(user);
            request.setAttribute("student", student);
            request.setAttribute("studentStat", student == null ? null : store.getStudentStat(student.getId()));
        }
        request.setAttribute("classStats", store.getClassStats());
    }
}
