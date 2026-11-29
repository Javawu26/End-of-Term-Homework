package com.gradeflow.web;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;

@WebServlet(name = "AnalysisServlet", urlPatterns = "/analysis")
public class AnalysisServlet extends BaseServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        if (!requireTeacher(request, response)) {
            return;
        }
        request.setAttribute("classStats", store.getClassStats());
        request.setAttribute("subjectStats", store.getSubjectStats());
        request.setAttribute("studentStats", store.getStudentStats());
        request.setAttribute("scoreDistribution", store.getScoreDistribution());
        render(request, response, "analysis");
    }
}
